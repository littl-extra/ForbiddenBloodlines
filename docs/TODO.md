# Forbidden Bloodlines: production todo

Micheal, 2026-12-25: stay on one thing until it is
production ready, then the next. Bouncing around
confuses everyone and makes mistakes and drift.
Introduce consumers, do not hide rows.

Order is the loop a player lives, Minute 1 to endgame.
Each item closes only when: core truth pinned, live
caller wired, page reads plain, render eyes-on both
orientations, suites green zero script errors, pushed,
phone verdict. Standards in docs/STANDARDS.md.
Vision in docs/VISION.md, design docs/DESIGN.md,
progression docs/PROGRESSION.md.

## 1. Settings consumers (current)

Every Settings row drives something real or the row
does not ship. Introduce the consumers.

- SFX volume: UiSound gain. Done, verify phone.
- Music volume: music bus / ambience gain consumer.
- Frame cap 30/60/Max: Engine.max_fps apply at boot
  and on change. Verify.
- Reduce motion: ui_motion and weather_air read it,
  motion settles instead of bouncing.
- Sensitivity: map/farm camera pan and pinch speed.
- Camera distance: default zoom offset map/farm/fight.
- Quality: art_quality tier for skins/textures.
- Air full/reduced/off: weather_air, already consumer,
  row joins Settings extra rows.
- Title Screen door joins Settings. Privacy summary
  row present.
- Settings reachable same surface from title and
  pause, origin returns where opened. Landed
  headless 2026-12-25: one factory surface both
  hosts, dead Controls row hidden, quality re-pins
  on change, title-open wrong-resource bug closed.
  Phone verdict closes item 1. Eyes 2026-12-25:
  portrait all rows plus Close visible; landscape
  fit landed headless (watchdog): rows shrink to
  viewport height, Close on screen, scrollbar gutter
  reserved, refit on open against real layout (hidden
  wrapped labels measured phantom heights). Eyes both
  hosts both orientations, pins in test_empire.
- Consumer audit 2026-12-25 (watchdog): music row
  was dead (Music bus has no players; tones render
  through UiSound), reduce motion never reached
  weather air, sensitivity missed pinch and fight
  pan. All three wired headless: music gain on
  pulse/ambience at authored default, air capped
  reduced under reduce motion, pinch scaled in
  farm/map/fight. Pins in test_empire. Battle pause
  also opened Settings with UiSound's resource, not
  the panel's, and labeled it Sound; both fixed,
  render tool battle host works again. Eyes both
  hosts, both orientations.
- Red at audit cleared 2026-12-25: all 18 suites
  green, zero script errors (2,152 PASS at watchdog
  run, farm_yard still landing). Main front sole
  pusher pipes; phone verdict closes item 1.
- Camera distance live 2026-12-25 (watchdog): farm
  read the row live, map and fight only baked it into
  entry zoom, so editing it in battle pause did
  nothing until the next fight. Now effective zoom
  applies in _apply_camera on all three, pan speed
  follows, battle Settings close re-applies camera.
  Pin in test_empire. All 18 suites green, zero
  script errors; eyes battle host both orientations,
  every row plus Close visible. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.

- Air live 2026-12-25 (watchdog): Air row and the
  Reduce motion air cap only applied next scene entry
  (weather read its mode once at configure). Now the
  panel refreshes live air on Air press and on
  Save/Close apply; explicit configure modes (render
  tools, tests) stay locked. Pins in test_weather.
  All 18 suites green, zero script errors; eyes both
  hosts both orientations, every row plus Close
  visible. LANDED-HEADLESS, main front pipes, phone
  verdict closes item 1.
- Settings doors 2026-12-25 (watchdog): the one
  surface lived only on title and battle pause; farm
  and map Menus had no door, so the player at home
  could not reach it. Both Menus now carry Settings
  through the same factory, Close returns to the
  Menu it opened from, Back closes the panel first,
  camera reapplies on close, taps and pinch refuse
  behind the panel. Pins in test_homestead and
  test_expedition; render tool covers all four
  hosts. All 18 suites green, zero script errors
  (2,163 PASS), scene boots clean; eyes farm and
  map both orientations, every row plus Close
  visible. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1.
- Map door restored 2026-12-25 (watchdog): the
  map-love landing overwrote expedition.gd from an
  older staging base and dropped the map Menu
  Settings door plus live Camera distance, leaving
  test_expedition red (2 FAIL, script error abort).
  Both restored on the map-love tree: Settings row
  fifth in Menu, Close returns to Menu, Back closes
  panel first, input refuses behind panel, effective
  zoom live in _apply_camera and pan. Pins already
  in test_expedition/test_empire, no floor change.
- Back saves Settings 2026-12-25 (watchdog): title
  and battle Back bare-hid the panel, dropping slider
  intent and live apply; farm had no Back handler at
  all, so the earlier Back claim was map-only truth.
  All three now close() like map: Back saves, applies
  consumers, returns to origin (title dim lifts,
  battle pause, farm Menu; farm Menu/Kitchen/report
  close next, root Back stays home). Title compliance
  panel Back no longer quits. Pins in test_homestead
  and test_battle_slice. All 20 suites green, zero
  script errors (2,262 PASS); eyes all four hosts
  both orientations, every row plus Close visible.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1.
- Reset and boot truth 2026-12-25 (watchdog): Reset
  to Defaults reset only the toolbox rows; Air and
  mute in the own file survived a reset claiming
  defaults. Reset now also returns Air to Full,
  lifts mute, refreshes label and live air. Boot had
  the same split: row showed SFX 80% while UiSound
  gain paid the own file's 100% until first Save;
  UiSound now syncs its cache from the row at boot,
  mute and air untouched. Pins in test_empire. All
  20 suites green, zero script errors; eyes title,
  farm, map, battle both orientations, every row
  plus Reset and Close visible. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.

- Pinch reaches phone 2026-12-25 (watchdog): map
  and fight zoomed only on magnify gestures, which
  never reached the phone (farm learned first), so
  pinch and its Sensitivity consumer were dead
  there. Both now track two raw touches like farm:
  spread zooms through pinch_factor, drag distance
  saturates so pinch never marches or selects, pan
  and tap refuse while two fingers are down, fight
  input refuses behind Settings like map/farm.
  A concurrent main-front landing overwrote the
  map half mid-run; restored on that tree, pin red
  would have caught it. Behavioral pins in
  test_expedition and
  test_battle_slice (real touch events, zoom moves).
  All 20 suites green, zero script errors; eyes map
  and battle Settings both orientations, every row
  plus Close visible. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1.
- Wheel pays Sensitivity 2026-12-25 (watchdog): farm
  wheel zoom read the row, map and fight wheel paid
  a flat 0.9/1.1, so Sensitivity was dead there.
  Both now divide by SettingsLive.wheel_factor,
  authored step exact at sensitivity 1. Pure pin in
  test_empire, behavioral wheel pins in
  test_expedition and test_battle_slice. All 21
  suites green, zero script errors (2,329 PASS);
  eyes all four hosts both orientations, every row
  plus Close visible. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1.
- Marker pulses pay Reduce motion 2026-12-25
  (watchdog): cache beacons, chevron, and brackets
  honored the row; objective ring/beacon/beam, path
  dots, Fight button pop, and the fight actor ring
  pulsed through it. All settle now, one read per
  map frame, world life keeps breathing. Baseline
  red fixed same slice: march popup dropped the node
  preview in both move branches (only Already-here
  carried it) and the label clipped it under the
  buttons; preview in every branch, label anchored
  with real room, landscape rect tall enough. Pins
  in test_maplove, test_battle_slice, test_expedition.
  All 21 suites green, zero script errors (2,332
  PASS); eyes march popup both orientations, preview
  clear of buttons. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1.
- Card, feed, turntable pay Reduce motion
  2026-12-25 (watchdog): press, stamp, greet, and
  banner honored the row; roster card flip, lab feed
  hop and rising hearts, and the portrait idle
  turntable moved through it. All settle now, hearts
  still fade in place so feeding reads, swipe spin
  stays the player's. Pins in test_animation with
  row-off positive control. Baseline red same slice:
  the 18:06 map landing re-dropped the march popup
  preview (computed, then discarded for a bare cost
  number) and the landscape popup height; both
  restored on that tree, pins already in
  test_expedition, no floor change. All 21 suites
  green, zero script errors (2,336 PASS); eyes
  Settings and march popup both orientations, every
  row plus Close visible, preview clear of buttons.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1.

- Fusion reveal pays Reduce motion 2026-12-25
  (watchdog): press, stamp, greet, banner, card,
  feed, turntable, markers, and air honored the row;
  the fusion ceremony spun, hopped, overshot, and
  burst through it. Now parents fade where they stand,
  child holds center at rest, no burst, ring keeps its
  gold without the swell, name holds still; fade, gold,
  name, and tones still read. Pins in test_fusion with
  row-off positive control, row pinned both ways so a
  saved row cannot fake either side. All 21 suites
  green, zero script errors (2,308 PASS); eyes Settings
  all four hosts both orientations, every row plus
  Close visible. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1.
- Camera distance dead travel 2026-12-25 (watchdog):
  the slider runs 6..30 but the zoom factor clamped
  at 2.0, saturating at 18, so the top half of the
  row moved no camera on farm, map, or fight. Factor
  now clamps to the slider's own endpoints, default
  9 still identity, junk still clamps. Pin in
  test_empire. All 21 suites green, zero script
  errors; eyes Settings title portrait and battle
  landscape, every row plus Close visible (renders
  all four hosts both orientations). LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
- Quality change warms its tier 2026-12-25
  (watchdog): repin only flipped the tier name, so
  the first body built after a Quality change paid
  synchronous generation for every kind, the hitch
  boot warming exists to prevent. Repin now warms
  like boot; cached or queued kinds no-op, so an
  unchanged row on Save/Close costs nothing. Pin in
  test_empire with cleared-cache positive control.
  All 21 suites green, zero script errors (2,352
  PASS); eyes Settings all four hosts both
  orientations, every row plus Close visible.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1.
- Talk bubbles pay Reduce motion 2026-12-25
  (watchdog): press, stamp, greet, banner, card,
  feed, turntable, markers, air, and fusion honored
  the row; farm and map talk bubbles still popped
  with overshoot through it. Pop rests at full size
  from frame one now, fade still reads, row off
  keeps the authored pop. Pins in test_homestead
  with row-off positive control. All 21 suites
  green, zero script errors (2,354 PASS); eyes
  Settings farm portrait and map landscape, every
  row plus Close visible (renders all four hosts
  both orientations). LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1.

- Victory and floaters pay Reduce motion
  2026-12-25 (watchdog): press, stamp, greet, banner,
  card, feed, turntable, markers, air, fusion, and talk
  bubbles honored the row; the winning squad and you
  still hopped with orbiting motes, and damage/heal
  numbers still rose through it. Winners stand still
  now, motes stay home, numbers hold where they landed
  and fade in place; victory panel, tones, and text
  still read. Pins in test_battle_slice and
  test_animation, row pinned both ways with row-off
  positive control. All 21 suites green, zero script
  errors; eyes Settings battle both orientations,
  every row plus Close visible (renders all four hosts
  both orientations). LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1.

- Sound row 2026-12-25 (watchdog): mute lived in
  the own file with no door; Reset lifted it, nothing
  could set or clear it, so a muted player had no way
  back short of defaults. Sound: On/Off row now
  toggles it live like Air, Reset and every open
  refresh the label (each host builds its own panel
  over one shared own file, so Air could go stale
  the same way). Pins in test_empire. All 21 suites
  green, zero script errors (2,359 PASS); eyes title
  portrait and battle landscape, every row plus
  Close visible (renders all four hosts both
  orientations). LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1.

- Capture ceremony pays Reduce motion 2026-12-25
  (watchdog): fusion, victory, floaters, markers, and
  talk bubbles honored the row; the net still spun,
  shook, and bounced, the NETTED card slammed in
  tilted, the prey thrashed and popped proud, and the
  net-window marker pulsed and spun. All settle now:
  arc, drape, cinch, settled crouch, ring fade, card
  fade, and tones still read, no burst or ring swell.
  Pins in test_animation with row-off positive
  controls. All 21 suites green, zero script errors
  (2,362 PASS); eyes Settings battle both
  orientations, every row plus Close visible (renders
  all four hosts both orientations). LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.

- Card swipe pays Sensitivity 2026-12-25 (watchdog):
  farm, map, and fight drags, pinch, and wheel paid
  the row; the roster card swipe paid a flat 0.012,
  so Sensitivity was dead there. Swipe turn now reads
  the row through SettingsLive.drag_turn, authored
  rate exact at 1, junk drag or row still. Pure pin
  in test_empire, behavioral pin in test_animation
  (real press and drag events, spin doubles at 2).
  Baseline red same slice: the 19:29 landing left
  child.queue_free() dedented out of the CT panel
  clear loop in main.gd, a parse error; restored
  into the loop, no other change. All 21 suites
  green, zero script errors (2,364 PASS); eyes
  Settings all four hosts both orientations, every
  row plus Close visible. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 1.
- Persistent tells pay Reduce motion 2026-12-25
  (watchdog): net window, capture, and victory tells
  settled under the row; the persistent markers beside
  them still spun and pulsed through it: stun stars,
  status tells (burn/poison/bleed/root/mark/smoke/
  slow/hold), keep heart, KO Zs, heat orbit, shield
  dome, hide tells, and trait flares. All rest visible
  now, one row read per rig frame, world life keeps
  breathing. Pure pins per status and trait plus
  behavioral pin in test_animation, row pinned both
  ways with row-off positive control. All 21 suites
  green, zero script errors (2,380 PASS); eyes
  Settings battle portrait and title landscape, every
  row plus Close visible (renders all four hosts both
  orientations). LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1.

- Combat impulses pay Reduce motion 2026-12-25
  (watchdog): persistent tells settled under the row;
  the impulses beside them still moved through it: hit
  recoil/roll/squash per bloodline, poise tremble,
  crack snap and spinning burst, hold brace, KO stagger
  and settle bounce, wake overshoot, stun lurch and
  shake-off wiggle. All settle now: hit flash, poise
  stress value, steady crack ring and hold chevrons,
  and the KO fall itself still read, world life keeps
  breathing. Pins in test_animation with row-off
  positive controls. All 21 suites green, zero script
  errors (2,385 PASS); eyes Settings battle both
  orientations, every row plus Close visible (renders
  all four hosts both orientations). LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
- Battle bursts pay Reduce motion 2026-12-25
  (watchdog): fusion and capture ceremonies held
  their bursts under the row, but the big-beat burst
  (crit, break, down, netted, failed net) and move
  dust still flew through it, capture's own _big_beat
  included. One burst_count gate now covers all
  three callers; splat, buzz, hitstop, and floater
  still read. Pure and behavioral pins in
  test_battle_slice, row pinned both ways with
  row-off positive control. All 21 suites green,
  zero script errors (2,388 PASS); eyes Settings
  battle both orientations, every row plus Close
  visible (renders all four hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.

- Ceremony tones pay Music 2026-12-25 (watchdog):
  ambience and the battle pulse paid the Music row;
  the fusion reveal arpeggio and victory fanfare
  paid SFX only, so turning music down still left
  the ceremonies at full blast. Both are pure note
  tables now, every note music, timing unchanged;
  part and state tones stay effects. Pins in
  test_fusion and test_battle_slice with effects
  positive control. All 21 suites green, zero script
  errors (2,390 PASS); eyes Settings title portrait
  and battle landscape, every row plus Close visible
  (renders all four hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1.
- Title door saves 2026-12-25 (watchdog): Back and
  Close saved slider intent, but the Title Screen
  door changed scene straight from farm, map, and
  battle, dropping unsaved rows on the way out.
  The factory closes before the door now, so intent
  saves and applies on every host; title host door
  is a no-op, already home. Pin strengthened in
  test_empire (door saves frame cap, applies, then
  reaches host). All 21 suites green, zero script
  errors (2,390 PASS); eyes Settings all four hosts
  both orientations, every row plus Close visible.
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1.

- Roster and lab doors 2026-12-25 (watchdog): the one
  surface lived on title, farm, map, and battle; the
  card page and the lab had no way to volume or motion.
  Both carry Settings through the same factory now:
  roster top center portrait, bottom left landscape,
  clear of card, arrows, counter, Map, and Squad; lab
  in the top row gap between title and Farm, locked
  with the orders during the ceremony. Close returns
  to the page, Back closes the panel first and saves,
  roster swipe refuses behind the panel, panel rides
  its own layer so a card refresh never draws over it.
  Pins in test_empire, test_fusion, and test_layout;
  render tool covers all six hosts. All 21 suites
  green, zero script errors (2,401 PASS); eyes roster
  and lab both orientations, every row plus Close
  visible (renders all six hosts both orientations).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1.
- No dead door home 2026-12-25 (watchdog): the
  Title Screen row shipped on the title itself,
  where its press only closed the panel, the player
  already home. The title host builds without it
  now, same dead-door class as Controls; the other
  five hosts keep the door. Pin in test_empire with
  the default-build door check as positive control.
  All 21 suites green, zero script errors (2,402
  PASS); eyes title both orientations, every row
  plus Close visible, no door; farm portrait keeps
  it (renders all six hosts both orientations).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1.


- Part and signature effects pay Reduce motion
  2026-12-25 (watchdog): bursts, ceremonies, tells,
  and impulses settled under the row; part-effect
  trail pop/sink, impact ring/splat/cloud/burst
  expansion and fly-out, part burst/ring, and the
  signature ring spin and shape geometry still moved
  through it. All rest at readable size and place and
  only fade now; arc, beam, and streak travel stays,
  it says who hit whom, like the net. Pins in
  test_battle_slice with row-off positive control.
  All 21 suites green, zero script errors; eyes
  Settings battle both orientations, every row plus
  Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.

- Dawn banner arrival wired 2026-12-25 (watchdog):
  banner_in was built and Reduce-motion gated but had
  no caller, so the dawn banner popped in full-size on
  farm and map. Both hosts run it on banner_shown now;
  first pose applies same frame (no flash), base
  offsets captured once so a mid-drop dismiss re-shows
  at the authored place. Behavioral pins in
  test_expedition and test_homestead, row pinned both
  ways with row-off positive control. All 21 suites
  green, zero script errors (2,410 PASS); eyes Settings
  farm portrait and map landscape, every row plus
  Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
- Signature beat pays Reduce motion 2026-12-25
  (watchdog): part and signature effects rested under
  the row, but the rig beat beside them still leaned,
  lifted, yawed, and squashed by family, its aura ring
  flared and spun, and the forbidden crown scaled and
  spun through it. Body stills now in every family,
  ring and crown rest at worn size unspun; envelopes
  keep timing, effect shape and tones still read. Pins
  in test_animation, row pinned both ways with row-off
  positive control. All 21 suites green, zero script
  errors (2,413 PASS); eyes Settings battle both
  orientations, every row plus Close visible (renders
  all six hosts both orientations). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1.

- Quality reaches you 2026-12-25 (watchdog): the
  row moved every creature skin tier, but the player
  body built at a hardcoded creator medium whatever
  it said. Best builds low, default Ultra keeps the
  shipped medium exact, Maximum builds high; creator
  ultra/max stay preview candy, never shipped. Pin
  in test_empire, behavioral builds all three tiers
  with default as positive control. All 21 suites
  green, zero script errors (2,414 PASS); eyes
  Settings farm portrait and battle landscape, every
  row plus Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
- Greet parked with evidence 2026-12-25 (watchdog):
  UiMotion.greet was built and Reduce-motion gated for
  title starter medallions, but the medallions left
  when the painted plate became the title screen, so
  it had no caller and the pinned title gains no
  motion to feed it. Parked note in ui_motion, pin in
  test_animation (note present, no title caller,
  banner_in positive control); revive only when a
  real medallion row ships. All 21 suites green, zero
  script errors (2,415 PASS); eyes Settings title
  portrait and battle landscape, every row plus Close
  visible (renders all six hosts both orientations).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1.
- Slider readouts 2026-12-25 (watchdog): every row
  drove something real, but the four slider rows said
  no value, so 80 and 85 percent looked the same on
  the track and sensitivity/camera distance were
  guesswork. Each slider now carries a plain readout
  (percent, times, one decimal) that restates saved
  truth on open and reset and rides the drag live;
  junk reads as no value. Pins in test_empire with
  drag and junk controls. All 21 suites green, zero
  script errors (2,417 PASS), scene boots clean;
  eyes title and battle portrait, title and farm
  landscape, every row plus Close visible (renders
  all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1.
- Music pays its own slider 2026-12-25 (watchdog):
  every tone paid the SFX cache first, so SFX at zero
  silenced music the player left up; the Music row was
  dead under it. Music now pays only its slider,
  scaled by the authored SFX default so defaults sound
  exact; effects pay SFX; Sound Off still mutes both.
  Pins in test_empire, pure and behavioral (SFX zero
  renders music, effects silent). Baseline red same
  slice: the single-creature den landing left stale
  pins (roster size, preview, chip, map Menu row
  count after the Fusion Lab door left on purpose);
  pins restated to the ruling, no floor lowered. All
  21 suites green, zero script errors (2,410 PASS);
  eyes title and map portrait, battle landscape,
  every row plus Close visible (renders all six
  hosts both orientations). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1.

- Rows preview live 2026-12-25 (watchdog): Sound and
  Air applied on press, but sliders and options only
  applied on Save/Close, so dragging volume changed
  nothing audible and the player set it blind. Every
  row now previews through the one apply path while
  the panel is open (panel resource adopted as live
  truth, no file write); Close/Back/Save still own
  persistence. Pin in test_empire (drag SFX and Music,
  consumers move before close, restore exact). All 21
  suites green, zero script errors (2,457 PASS); eyes
  title portrait and battle landscape, every row plus
  Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
- Reset resets live 2026-12-26 (watchdog): Reset
  saved defaults and showed defaults, but the refresh
  after it fired live preview mid-restate, copying the
  still-stale Quality, Frame cap, and Reduce motion
  widgets back over the resource, so those rows stayed
  live on pre-reset values until Close. Refresh sets
  rows silently now; readouts restate themselves and
  applied owns live truth, player drags still preview.
  Pin in test_empire with pre-reset live positive
  control. All 21 suites green, zero script errors
  (2,458 PASS); eyes Settings title and battle both
  orientations, every row plus Close visible (renders
  all six hosts both orientations). INDEX
  regenerated. PUSHED-97e2a7f, phone verdict closes
  item 1.
- Camera distance previews live 2026-12-26
  (watchdog): volume rows previewed while open, but
  Camera distance only adopted into the resource;
  hosts reapplied their camera on Close, so dragging
  the row showed nothing until the panel left. The
  one apply path now reapplies the host camera where
  one exists (farm, map, battle), so preview, Save,
  and Reset all move it live. Behavioral pin in
  test_homestead (drag moves farm camera while open,
  restore exact). All 21 suites green, zero script
  errors (2,459 PASS); eyes Settings farm portrait
  and battle landscape, every row plus Close visible
  (renders all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1.
- Volume release blips 2026-12-26 (watchdog): rows
  previewed gain live, but nothing sounded while a
  volume slider dragged (ambience sparse, battle
  pulse behind pause), so the value was still set
  blind. Releasing a volume drag now plays one short
  tone at the new gain, SFX in the click voice paying
  SFX, Music a held note paying only Music; Sound Off
  still mutes both. Behavioral pin in test_empire
  with muted negative control. All 21 suites green,
  zero script errors (2,550 PASS); eyes Settings
  title portrait and battle landscape, every row
  plus Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
- No bare-hide exits 2026-12-26 (watchdog): Back and
  Close saved, but battle unpause and the title panel
  swap bare-hid an open Settings, dropping slider
  intent and live apply, the loss Back was fixed for.
  Both close through close() now; battle closes first
  so the origin return cannot resurface pause over
  resumed play. Behavioral pins in test_battle_slice.
  All 21 suites green, zero script errors (2,552
  PASS); eyes Settings title portrait and battle
  landscape, every row plus Close visible (renders
  all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1.
- One button scheme 2026-12-26 (watchdog): Sound,
  Air, and Title Screen wore indigo stone and gold
  while Back, Quality, Frame cap, Reduce motion,
  Save, Reset, and Close stayed plain default, two
  button languages on one panel. The factory now
  styles every panel button it did not already style;
  press settle rides along, Reduce motion stills it.
  Pin in test_empire against the Sound row as
  positive control. All 21 suites green, zero script
  errors (2,553 PASS); eyes title portrait and
  battle landscape, every row plus Close visible
  (renders all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1.

- Air label tells cap truth 2026-12-26 (watchdog):
  Reduce motion caps Full air at Reduced live, but
  the Air row read only the saved mode, so it said
  Air: Full while the air ran reduced and the first
  press (Full to Reduced) changed nothing visible.
  Capped Full now reads Air: Reduced (Reduce motion),
  toggling Reduce motion restates the row at once,
  uncapped states read plain. Pin in test_empire with
  plain-state positive control. All 21 suites green,
  zero script errors (2,554 PASS); eyes title
  portrait and battle landscape, every row plus
  Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.

- Vibration door 2026-12-26 (watchdog): battle big
  beats and confirmed marches buzzed the phone with
  no row to stop them, Sound Off included, and the
  haptics pulse() bypassed the enabled gate play()
  already paid. Vibration: On/Off row beside Sound
  (sibling toggles share one row; a full extra row
  pushed Close below the landscape fold), own-file
  field default on, junk reads on, boot syncs the
  gate like mute, Reset defaults it, label refreshes
  on open. Pins in test_empire with pulse gate and
  reload controls. All 21 suites green, zero script
  errors; eyes title portrait and battle landscape,
  every row plus Close visible (renders all six
  hosts both orientations). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1.

- Option and check rows join the scheme 2026-12-26
  (watchdog): one button scheme styled every Button,
  but Quality, Frame cap, and Reduce motion are
  option/check BaseButton siblings, so they stayed
  plain default, sat still under press, and pressed
  silent while every Button settled and clicked. The
  factory styles BaseButton now, press settle and the
  UiSound click hook take BaseButton, Reduce motion
  stills the settle like any button. Pins in
  test_empire (scheme loop over BaseButton with settle
  meta, real option/check nodes through the click hook,
  Button positive control). All 21 suites green, zero
  script errors; eyes title portrait and battle
  landscape, every row plus Close visible (renders
  all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1.

- Scrollbar joins the scheme 2026-12-26
  (watchdog): buttons, option, and check rows wore
  indigo and gold, but landscape overflow showed a
  full-height pale blue fat scrollbar beside the
  panel, a third language on the surface. The factory
  restyles it through FatScrollbar opts: deep indigo
  track, gold grabber, brighter under the finger,
  same fat thumb. Pin in test_empire against the
  Sound row gold as positive control. All 21 suites
  green, zero script errors (2,557 PASS); eyes title
  portrait and battle landscape, every row plus
  Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.

- Sliders join the scheme 2026-12-26
  (watchdog): buttons, option/check rows, and the
  scrollbar wore indigo and gold, but the four sliders
  filled sage green with a brown-rimmed grabber, the
  only green on the panel. The factory restyles them
  through FatSlider opts: deep indigo track, gold fill,
  brighter under the finger, cream grabber rimmed gold,
  same fat thumb. Pin in test_empire against the Sound
  row gold as positive control. All 21 suites green,
  zero script errors (2,558 PASS); eyes title portrait
  and battle landscape, every row plus Close visible
  (renders all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes, phone
  verdict closes item 1.

- Dropdowns join the scheme 2026-12-26
  (watchdog): buttons, option/check rows, scrollbar,
  and sliders wore indigo and gold, but tapping
  Quality or Frame cap opened a default grey menu
  over the panel. The factory styles every option
  popup now: deep indigo panel, gold border, cream
  words at row size, raised row under the finger.
  Pin in test_empire against the Sound row gold as
  positive control. All 21 suites green, zero script
  errors (2,529 PASS); eyes open Quality dropdown
  title portrait and landscape, menu in scheme,
  every row plus Close visible (renders all six
  hosts both orientations). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1.
- Switch joins the scheme 2026-12-26 (watchdog):
  buttons, option/check rows, scrollbar, sliders, and
  dropdowns wore indigo and gold, but the Reduce
  motion toggle itself stayed the engine's small grey
  pill. Fat drawn faces now: deep track and cream knob
  left when off, gold track and cream knob home right
  when on, gold rim both ways, disabled dims. First
  size pushed Close below the landscape fold; icon and
  row margins slimmed until Close read on screen again.
  Pin in test_empire against the Sound row gold as
  positive control. All 21 suites green, zero script
  errors (2,560 PASS); eyes title portrait and battle
  landscape, every row plus Close visible (renders all
  six hosts both orientations). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1.
- Dropdown arrow and words join the scheme
  2026-12-26 (watchdog): the open menu and switch
  wore indigo and gold, but the closed Quality and
  Frame cap rows kept the engine's thin grey chevron,
  and _apply_sizes shrank Button and CheckButton rows
  while walking past the OptionButton sibling, so
  their words stayed default size on a short screen
  and fed the landscape overflow. Fat gold chevron
  drawn like the switch faces; option rows now shrink
  with every other row. Pin in test_empire against
  the Sound row gold and size as positive control.
  All 21 suites green, zero script errors; eyes title
  portrait and battle landscape, every row plus Close
  visible (renders all six hosts both orientations).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1.
- Panel and labels join the scheme 2026-12-26
  (watchdog): every control wore indigo and gold, but
  they sat on the pause toolkit's generic near-black
  panel and every row label, readout, and the title
  spoke engine white beside the buttons' cream. Panel
  pays the one panel language now; labels cream, title
  bright gold, privacy muted as the footnote it is.
  Pin in test_empire against the Sound row as positive
  control. All 21 suites green, zero script errors;
  eyes title portrait and battle landscape, every row
  plus Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.

- Backdrop joins the scheme 2026-12-26
  (watchdog): title dimmed behind the panel, but
  farm, map, battle, roster, and lab floated it over
  the bright live scene, a card pasted on gameplay
  with outside words competing with the rows. The
  factory now dims behind the panel on every
  off-title host, eating outside taps without
  closing; title skips it, its own dim already pays
  and two dims would bury the art twice. Pin in
  test_empire with title build as positive control.
  All 21 suites green, zero script errors (2,563
  PASS); eyes title portrait and battle landscape,
  scene dimmed, title unchanged, every row plus
  Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.

- Vibration answers in the hand 2026-12-26
  (watchdog): volume rows blip on release so the
  player can judge the gain, but Vibration On only
  changed its label, nothing told the hand the buzz
  it just allowed works. Turning it on now pays the
  confirmed-march 30ms once; the press that stops
  the buzz stays silent. Haptics pulse() records
  count and last ms like play() already did, so the
  pin verifies the buzz headless. Pin in test_empire
  with off-press negative control. All 21 suites
  green, zero script errors (2,564 PASS); eyes title
  portrait and battle landscape, every row plus
  Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.

- Landscape fit tells the truth 2026-12-26
  (watchdog): off-title hosts carry the Title Screen
  row title does not, and at the 0.65 shrink floor
  their content still ran 5px past the scroll area,
  Close clipped at the fold under a full-height gold
  scrollbar slab for a 5px scroll. Rows and fonts
  shrank, the fourteen 4px gaps between them never
  did. Gaps pay the fit factor now, full size keeps
  the authored 4. The old pin compared content to
  panel height (margins included) and passed over
  the clip; it reads the scroll viewport now, bar
  hidden, both orientations, red before green. All
  21 suites green, zero script errors (2,564 PASS);
  eyes battle landscape and title portrait (renders
  all six hosts both orientations), slab gone,
  Close whole. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
- Save answers on its face 2026-12-26 (watchdog):
  Save replied with a click only, so Sound Off showed
  nothing and a failed write looked exactly like a
  saved one, the write result swallowed. The button
  now reads Saved or Save failed in plain words until
  a row changes, and open/Reset restate the action
  word. Pin in test_empire with row-change rearm and
  failure-word controls. All 21 suites green, zero
  script errors (2,565 PASS); eyes title portrait and
  battle landscape, every row plus Save and Close
  visible (renders all six hosts both orientations).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1.
- Extra rows rearm Save 2026-12-26 (watchdog): Save
  answered on its face until a row changed, but the
  rearm lived in the toolbox rows only, so Sound,
  Vibration, and Air presses left Saved (or Save
  failed) standing over a change it never answered
  for. The factory connects all three presses to the
  same action-word restate. Pin in test_empire, red
  before green, states restored. 20 of 21 suites
  green, zero script errors (2,559 PASS); eyes title
  and battle portrait, battle landscape, every row
  plus Save and Close visible (renders all six hosts
  both orientations). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1. Baseline red, not this slice:
  test_expedition 6 FAIL (den fight/respawn/preview,
  march chip) on the 08:47 src/expedition.gd landing,
  before this run; main front owns that slice.

- Exits answer a failed save 2026-12-26 (watchdog):
  Save answered on its face, but Close, Back, and the
  Title door swallowed the same write failure and hid
  the panel exactly as if it had landed, rows silently
  reverting next launch. First failed exit now stays
  open reading Save failed and reports nothing closed;
  a row change disarms so the next exit retries the
  write; a second exit with no change leaves anyway,
  values already live, so a full disk warns but never
  traps. Title door, battle unpause, and title panel
  swap respect the refusal instead of burying it.
  Pin in test_empire with good-path positive control.
  20 of 21 suites green, zero script errors; eyes title
  portrait and battle landscape, every row plus Save
  and Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
  Baseline red unchanged, not this slice:
  test_expedition 6 FAIL (den fight/respawn/preview,
  march chip) on the 08:47 src/expedition.gd landing;
  main front owns that slice.
- Extra rows disarm the failed exit 2026-12-26
  (watchdog): Sound, Vibration, and Air rearmed Save's
  face but not the failed-exit disarm, so after a
  failed Close an extra-row press let the next exit
  leave without retrying the write. One
  note_row_changed seam now pays face and disarm for
  toolbox and extra rows alike. Pin in test_empire,
  red before green, states restored. 21 of 22 suites
  green, zero script errors (2,608 PASS); eyes title
  portrait and battle landscape, every row plus Save
  and Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
  Baseline red unchanged, not this slice:
  test_expedition 6 FAIL (den fight/respawn/preview,
  march chip); main front owns that slice.
- Reset disarms the failed exit 2026-12-26
  (watchdog): Reset changes every row at once and
  restated Save's face through _refresh, but left a
  failed exit armed, so Close after Reset left over
  a failed write of the reset values with no warning.
  Reset now pays the note_row_changed seam like every
  other row change. Pin strengthened in test_empire,
  red before green. 21 of 22 suites green, zero
  script errors (2,627 PASS), scene boots clean;
  eyes title portrait and battle landscape, every
  row plus Save, Reset, and Close visible (renders
  all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice.
- Extra rows answer their own failed write
  2026-12-26 (watchdog): Sound, Vibration, and Air
  persist to the own file on their press, and that
  write's failure was swallowed whole: the label
  flipped, Save read plain, Close left over a toolbox
  save that never touched the own file, and the row
  silently reverted next launch. A failed extra press
  (Reset's extras included) now reads Save failed at
  once, and Save and every exit retry the own write
  through one extra-save seam, holding the first exit
  like any failed save. Pin in test_empire, red before
  green, good-path extra presses as positive control.
  21 of 22 suites green, zero script errors (2,629
  PASS), scene boots clean; eyes title portrait and
  battle landscape, every row plus Save and Close
  visible (renders all six hosts both orientations).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main front
  owns that slice.
- Reset answers what it brings back 2026-12-26
  (watchdog): a volume release blips and Vibration
  On buzzes, but Reset lifting mute and restoring
  vibration said nothing: its click fired while
  still muted (the extras unmute after it) and no
  buzz followed, so the player could not tell sound
  was back. Reset now blips when it unmutes and
  buzzes the confirmed-march 30ms when it restores
  vibration; already-default Reset is just its
  click. UiSound records tones that actually
  sounded (tones_played, like Haptics pulse_count)
  so the pin verifies the answer headless. Pin in
  test_empire, red before green, already-default
  Reset as negative control. 22 of 23 suites green,
  zero script errors (2,755 PASS), all six scene
  boots clean; eyes title portrait and battle
  landscape, every row plus Save, Reset, and Close
  visible (renders all six hosts both orientations).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice.
- Preview writes no file 2026-12-26 (watchdog):
  rows previewed live with no file write claimed, but
  the live apply persisted the own volume cache on
  every drag tick, so SFX alone survived an app kill
  mid-preview while every other row reverted, and a
  Save failed face could stand over a volume that had
  already landed. Live gain moves through
  set_volume_live now; Save, Close, and Reset persist
  it with the extra rows. Pin in test_empire, red
  before green, save-persists positive control. 22 of
  23 suites green, zero script errors (2,756 PASS);
  eyes title portrait and battle landscape, every row
  plus Save, Reset, and Close visible (renders all six
  hosts both orientations). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice.
- Build adopts live truth 2026-12-26 (watchdog):
  every scene builds a fresh Settings resource from
  the file, but the live consumer cache kept pointing
  at the last scene's panel resource (adopt ran only
  on apply), so preview or failed-save values the
  file never took kept paying consumers while the new
  panel showed saved truth, until a row change or
  Close re-adopted. The factory adopts its resource
  at build now: panel and consumers share one truth
  from scene entry. Pin in test_empire, red before
  green, stale first surface as positive control.
  22 of 23 suites green, zero script errors (2,757
  PASS); eyes title portrait and battle landscape,
  every row plus Save, Reset, and Close visible
  (renders all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice.
- Build and open apply saved truth 2026-12-26
  (watchdog): build adopting its resource only moved
  the cache pointer, and open reloads the rows from
  the file, but neither reapplied side-effect
  consumers, so Engine frame cap, the UiSound volume
  cache, and the quality tier kept paying preview or
  failed-save values while the panel showed saved
  rows. Build and open now run the one apply path.
  Pin in test_empire, red before green, stale 999 cap
  as positive control. 22 of 23 suites green, zero
  script errors (2,758 PASS), scene boots zero script
  errors; eyes title portrait and battle landscape,
  every row plus Save, Reset, and Close visible
  (renders all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice.

- Air pays live truth 2026-12-26 (watchdog): Sound
  and Vibration pay the own resource in memory even
  when their write fails, but the air refresh read
  the file, so a failed Air or Reset write flipped
  the label while the old mode kept running under
  it until a retry landed. The panel now passes
  the live mode under the Reduce motion cap through
  WeatherAir.refresh_mode; explicit configure modes
  stay locked. Pin in test_empire, red before green,
  emitters before the presses as positive control.
  22 of 23 suites green, zero script errors (2,759
  PASS); eyes title portrait and battle landscape,
  every row plus Save, Reset, and Close visible
  (renders all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice.

- Reset answers its own failed write 2026-12-26
  (watchdog): Reset persists the toolbox file on
  its press, but reset() dropped the write's answer,
  so a failed Reset left defaults on the rows under
  a plain Save face while the file kept the old
  values, reverting next launch if the app died
  before Close retried. reset() now reports the
  write (and pays the panel's save path), a failed
  Reset reads Save failed at once, and Close holds
  once like any failed save. Pin in test_empire,
  red before green. 22 of 23 suites green, zero
  script errors (2,760 PASS), six scene boots
  clean; eyes title portrait and battle landscape,
  every row plus Save, Reset, and Close visible
  (renders all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice.

- Settings reopen at the top 2026-12-26
  (watchdog): the scroll position survived Close,
  so a player who scrolled to Close on a short
  screen reopened mid-list with the first rows
  above the fold and no sign they existed. Open
  resets the scroll to the top row on every host.
  Pins in test_empire, red before green with
  overflow positive control. 22 of 23 suites green,
  zero script errors (2,762 PASS), six scene boots
  clean; eyes title portrait and battle landscape,
  every row plus Save, Reset, and Close visible
  (renders all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice.
- Dropdown choices answer 2026-12-26 (watchdog):
  opening Quality or Frame cap clicked, but choosing
  from the menu committed silent, and neither row
  changes anything visible in the panel, so the
  choice landed with no reply at all while every
  other commit answers (volume blip, Vibration buzz,
  Save face). Selection now tones in the click voice
  paying SFX; Sound Off still mutes it, and open/Reset
  restates set selected without the signal so only a
  player's choice speaks. Pin in test_empire, red
  before green, muted negative control. 22 of 23
  suites green, zero script errors (2,763 PASS);
  eyes title portrait and battle landscape, every
  row plus Save, Reset, and Close visible (renders
  all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice.
- Sensitivity and camera releases answer 2026-12-26
  (watchdog): volume releases blipped and dropdown
  choices toned, but Sensitivity and Camera distance
  drags committed silent, and sensitivity changes
  nothing visible in the panel at all. Release now
  tones in the click voice paying SFX; an unchanged
  release stays silent and Sound Off still mutes it.
  Pin in test_empire, red before green, unchanged and
  muted negative controls. 22 of 23 suites green,
  zero script errors (2,764 PASS); eyes title
  portrait and battle landscape, every row plus Save,
  Reset, and Close visible (renders all six hosts
  both orientations). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice.

- Sound On answers, pinned 2026-12-26 (watchdog):
  every commit answered and was pinned except the
  Sound row itself: turning it back On clicked only
  because the factory handler connects before the
  row enters the tree and unmutes before UiSound's
  click hook fires, the same connection-order class
  that muted Reset's click before its blip. Order
  marked load-bearing in the factory; pin
  strengthened in test_empire, On tones exactly
  once, Off silent as negative control. 22 of 23
  suites green, zero script errors (2,764 PASS);
  eyes title portrait and battle landscape, every
  row plus Save, Reset, and Close visible (renders
  all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice.
- Unpause holds on failed save 2026-12-26
  (watchdog): the failed-exit entry claimed battle
  unpause respects a refused close, but _set_paused
  dropped close()'s answer and resumed anyway, so a
  failed save held Settings open reading Save failed
  while the fight ran behind it and the origin its
  Close returns through was cleared. First unpause
  now stays paused under the warning; the second is
  the second exit and leaves. Pin in
  test_battle_slice, red before green, good-path
  unpause as positive control. 22 of 23 suites
  green, zero script errors (2,765 PASS); eyes
  battle portrait and landscape, every row plus
  Save, Reset, and Close visible (renders all six
  hosts both orientations). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice.
- Privacy rests as the footnote 2026-12-26
  (watchdog): the privacy summary was added first of
  the extra rows, so it sat between Reduce motion and
  the Sound/Vibration toggles, three lines of small
  print splitting the controls the player operates.
  Added last now: below Air and the Title Screen door,
  above Save, where a footnote belongs; controls read
  contiguous top to bottom. Pin in test_empire, red
  before green, Air order as positive control. 22 of
  23 suites green, zero script errors (2,766 PASS);
  eyes title portrait and battle landscape, every row
  plus Save, Reset, and Close visible (renders all six
  hosts both orientations). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice.
- Quality words climb 2026-12-26 (watchdog): the
  lowest Quality tier wore its internal name "Best
  quality" under Ultra and Maximum, so the bottom
  of the row read as the top in plain words. Player
  words climb High, Ultra, Maximum now; internal
  tier names and ids unchanged. Pin in test_empire,
  red before green, Frame cap ids as positive
  control. 22 of 23 suites green, zero script
  errors (2,767 PASS); eyes title portrait and
  battle landscape, every row plus Save, Reset, and
  Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
  Baseline red unchanged, not this slice:
  test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice.
- Reset answers Music it brings back 2026-12-26
  (watchdog): Reset lifting mute blips and restoring
  vibration buzzes, but Music at zero came back to
  60% under an SFX click only, so the silenced row
  never spoke its return. SFX at zero is already
  answered by the click itself (the toolbox reset
  restores that gain before the click hook fires);
  Music now answers in its own voice, pre-reset value
  captured on button_down because the toolbox handler
  runs first and restores the row. Pin in test_empire,
  red before green, already-default Reset as negative
  control. 22 of 23 suites green, zero script errors
  (2,768 PASS); eyes title portrait and battle
  landscape, every row plus Save, Reset, and Close
  visible (renders all six hosts both orientations).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice.
- Privacy reads as small print 2026-12-26
  (watchdog): the footnote rested below the rows in
  muted ink, but _apply_sizes sized every label
  alike, so its small print read at full row size,
  three lines competing with the controls. Footnote
  words run at footer size now. The shrink exposed
  the fit loop stopping short: four proportional
  passes ran out 3px past the landscape scroll area
  once the first shrink landed higher, Close clipped
  under the fat bar; the loop iterates to the fit or
  the floor. Pin in test_empire, red before green,
  Sound row and title sizes as positive controls;
  landscape fit pin caught the loop. 22 of 23 suites
  green, zero script errors (2,769 PASS); eyes title
  portrait and landscape and battle landscape, every
  row plus Save, Reset, and Close visible, no
  scrollbar (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
  Baseline red unchanged, not this slice:
  test_expedition 6 FAIL (den fight/respawn/preview,
  march chip); main front owns that slice.
- Slider focus joins the scheme 2026-12-26
  (watchdog): buttons, options, and the check row
  paid a styled focus face, but a slider grabs focus
  on the touch that drags it and kept the engine's
  grey outline after release, the one plain ring on
  the panel. Gold border now, center clear so track
  and fill read through it. Pin in test_empire, red
  before green, Sound focus as positive control.
  22 of 23 suites green, zero script errors (2,770
  PASS); eyes title portrait and battle landscape,
  every row plus Save, Reset, and Close visible, no
  scrollbar (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
  Baseline red unchanged, not this slice:
  test_expedition 6 FAIL (den fight/respawn/preview,
  march chip); main front owns that slice.
- Dropdown radio marks join the scheme 2026-12-26
  (watchdog): the open Quality/Frame cap menu wore
  indigo and gold, but its choice marks stayed the
  engine's, unselected a near-black dot lost on the
  indigo ground and selected a grey-white ring, so
  the current choice read by the hover bar alone.
  Drawn faces now: gold ring both ways, dimmed when
  unchosen, cream center only on the chosen row.
  Pin in test_empire, red before green, Sound gold
  as positive control. 22 of 23 suites green, zero
  script errors (2,771 PASS); eyes open Quality
  dropdown both orientations, marks read at a
  glance, plus title portrait and battle landscape,
  every row plus Save, Reset, and Close visible, no
  scrollbar (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
  Baseline red unchanged, not this slice:
  test_expedition 6 FAIL (den fight/respawn/preview,
  march chip); main front owns that slice.
- Dropdown rows share one width 2026-12-26
  (watchdog): Quality and Frame cap are sibling
  dropdowns, but each sized to its longest word, so
  their left edges ragged against each other while
  every other row aligned. One shared width wider
  than either longest word, paying the panel scale
  not the landscape fit shrink (panel width never
  shrinks there; a width paying the shrink fell back
  under each longest word and ragged again, caught
  on the landscape render). Pin in test_empire, red
  before green at full size and at the fit floor,
  equal heights as positive control. 22 of 23 suites
  green, zero script errors (2,772 PASS); eyes title
  portrait and battle landscape, dropdown edges
  aligned, every row plus Save, Reset, and Close
  visible, no scrollbar (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
  Baseline red unchanged, not this slice:
  test_expedition 6 FAIL (den fight/respawn/preview,
  march chip); main front owns that slice.
- Header title centers on the panel 2026-12-26
  (watchdog): Back took its width on the left and
  nothing balanced it on the right, so Settings
  centered in the space Back left, visibly right of
  the panel center. A spacer matching Back at every
  fit centers it. Pin in test_empire, red before
  green at full size and at the fit floor, Back's
  word as positive control. 22 of 23 suites green,
  zero script errors (2,773 PASS); eyes title
  portrait and battle landscape, title centered,
  every row plus Save, Reset, and Close visible, no
  scrollbar (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
  Baseline red unchanged, not this slice:
  test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice.

- Slider remainder reads 2026-12-26 (watchdog):
  the gold fill and cream grabber wore the scheme,
  but the track past the knob paid the panel's own
  deep indigo, so the slider vanished into the
  ground and its range did not read at a glance;
  Camera distance at 9 of 30 looked finished.
  Remainder is raised indigo now, gold fill still
  outshines it. Pin in test_empire, red before
  green, gold fill as positive control. 22 of 23
  suites green, zero script errors (2,774 PASS);
  eyes title portrait and battle landscape,
  remainder reads on all four sliders, every row
  plus Save, Reset, and Close visible, no
  scrollbar (renders all six hosts both
  orientations). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice.


- Landed save disarms the failed exit 2026-12-26
  (watchdog): Close failed and armed the
  leave-anyway press, then Save succeeded, but the
  arm survived it, so a later write failure let
  Close leave over rows no warning ever answered
  for. A write that lands disarms in _save now,
  Save and exit alike. Pin in test_empire, red
  before green, failed-exit sequence as positive
  control. 22 of 23 suites green, zero script
  errors (2,775 PASS); eyes title portrait and
  battle landscape, every row plus Save, Reset, and
  Close visible (renders all six hosts both
  orientations). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice.

- Slider key steps answer 2026-12-26 (watchdog): a
  focused slider steps on arrow keys and pad buttons
  with no drag, so no drag_ended ever fired and the
  value landed silent, volume unjudgeable at the gain
  just set. gui_input captures the value before the
  slider moves and answers deferred in the row's own
  voice once preview applies it; a step that cannot
  move the row stays silent, mouse and touch keep
  the release blip alone. Pin in test_empire, red
  before green, Music at SFX zero as positive
  control. 22 of 23 suites green, zero script errors
  (2,776 PASS); eyes title portrait and battle
  landscape, every row plus Save, Reset, and Close
  visible (renders all six hosts both orientations).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice.

- Slider wheel steps answer 2026-12-26 (watchdog):
  a wheel notch over a slider steps it with no drag
  and no key, so the release blip and the key-step
  answer both walked past it and the value landed
  silent, volume unjudgeable at the gain just set.
  Wheel notches join the gui_input capture and
  answer deferred in the row's own voice once
  preview applies the step; a notch that cannot move
  the row stays silent. Pin in test_empire, red
  before green, Music at SFX zero as positive
  control; headless mouse routing is dead, so the
  seam emits like the drag_ended pins. 22 of 23
  suites green, zero script errors (2,777 PASS);
  eyes title and battle portrait and battle
  landscape, every row plus Save, Reset, and Close
  visible (renders all six hosts both orientations).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice.

- Scrollbar focus joins the scheme 2026-12-26
  (watchdog): track and grabber wore indigo and gold
  and every slider paid a gold focus ring, but the
  bar itself kept the engine's grey outline, so
  dragging it on a short screen left the one plain
  ring on the panel standing after release. One
  shared _focus_ring construction now pays sliders
  and bar alike, center clear so the grabber reads
  through. Pin in test_empire, red before green,
  slider focus as positive control. 22 of 23 suites
  green, zero script errors; eyes title portrait
  and battle landscape, every row plus Save, Reset,
  and Close visible (renders all six hosts both
  orientations; bar hidden at fit, ring pinned).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice.

- Focused words join the scheme 2026-12-26
  (watchdog): every button face wore indigo and gold
  and the words spoke cream, but ButtonStyle never
  paid the focus or hover-pressed word colors, so a
  focused row's words fell back to engine grey-white
  and Reduce motion switched on under the finger
  spoke plain white, the one plain ink on the panel.
  Both states pay the hover words in button_style,
  the scheme owner, so every host pays with it. Pin
  in test_empire, red before green, hover words as
  positive control. 22 of 23 suites green, zero
  script errors (2,779 PASS); eyes title portrait
  and battle landscape, every row plus Save, Reset,
  and Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
  Baseline red unchanged, not this slice:
  test_expedition 6 FAIL (den fight/respawn/preview,
  march chip); main front owns that slice.

- Icon states join the scheme 2026-12-27
  (watchdog): faces and words paid every state, but
  ButtonStyle never paid the icon colors, so an icon
  kept the engine's white hover, pressed, and focus
  and white at 0.4 alpha disabled, and a disabled
  Fight icon washed toward the dim face while its
  words paid muted cream. Bright states pay the
  hover words, disabled pays the disabled words, in
  button_style, the scheme owner; normal stays
  white, painted art and the drawn switch and
  chevron untinted at rest. Pin in test_empire, red
  before green, hover and disabled words as positive
  controls. 22 of 23 suites green, zero script
  errors (2,780 PASS); eyes title portrait and
  battle landscape, every row plus Save, Reset, and
  Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
  Baseline red unchanged, not this slice:
  test_expedition 6 FAIL (den fight/respawn/preview,
  march chip); main front owns that slice.

- Reduce motion settles farm ambient life
  2026-12-27 (watchdog): UI, weather air, and
  creature bob read the row, but the farm's ambient
  poses never did, so crops kept swaying, pond
  ripples kept growing, oven smoke kept rising,
  and the ember kept breathing under Reduce motion.
  FarmLife poses pay the row now, homestead passes
  live truth: sway rests at zero, rings and puffs
  hold their staggered places, ember glows steady
  while cooking and stays dark on an empty oven.
  Work motion (chores, hens, wheel) is the farm
  telling its truth and stays. Pin in
  test_farm_life, red before green, unreduced
  sway and ember breath as positive controls.
  22 of 23 suites green, zero script errors
  (2,781 PASS); eyes farm both orientations and
  settings title portrait and battle landscape,
  every row plus Save, Reset, and Close visible
  (renders all six hosts both orientations).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition
  6 FAIL (den fight/respawn/preview, march chip);
  main front owns that slice.

- Quality applies to bodies on screen 2026-12-27
  (watchdog): Camera distance previewed live and
  volume answered at once, but Quality only re-pinned
  the tier for the next body built, so choosing it on
  the farm changed nothing visible until the next
  scene. The one apply path now refreshes skin
  textures under the host when the tier actually
  moves (skin_kind meta names the kind, tint and rim
  ride the material), gated so slider ticks cost
  nothing. Pin in test_empire, red before green,
  ultra width and unchanged-apply texture identity as
  controls. 22 of 23 suites green, zero script
  errors (2,782 PASS); eyes Settings title portrait
  and battle landscape, every row plus Save, Reset,
  and Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
  Baseline red unchanged, not this slice:
  test_expedition 6 FAIL (den fight/respawn/preview,
  march chip); main front owns that slice.

- Quality rebuilds you on screen 2026-12-27
  (watchdog): creature skins refreshed under the
  host when the tier moved, but your body's geometry
  tier is baked at build, so you kept the old tier
  until the next scene while every creature changed
  around you. The one apply path now rebuilds the
  avatar in place on a tier move, pose, walk, and
  timed beats carried over, net rehung; unchanged
  apply leaves the body alone. Pin strengthened in
  test_empire, red before green, medium build and
  unchanged inner as controls. 22 of 23 suites
  green, zero script errors (2,782 PASS); eyes
  Settings title portrait and battle landscape,
  every row plus Save, Reset, and Close visible
  (renders all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition
  6 FAIL (den fight/respawn/preview, march chip);
  main front owns that slice.
- Farm pan pays Camera distance 2026-12-27
  (watchdog): the row moved the farm camera and map
  and fight pan speed followed it, but farm pan speed
  and pan bounds read the raw pinch zoom, so at
  distance 30 the ground crawled under the finger
  and the target could park in a corner the far
  camera already shows whole, while a near camera
  could not reach the corners it cropped. Effective
  zoom (pinch times the row factor) now pays pan
  delta and bounds; pan_delta clamps to the slider's
  own effective endpoints instead of saturating at
  the pinch ceiling, default distance exact. Pins in
  test_farm_yard and test_homestead, red before green,
  default-distance drag as positive control. 22 of 23
  suites green, zero script errors (2,785 PASS); eyes
  Settings farm both orientations, every row plus
  Save, Reset, and Close visible (renders all six
  hosts both orientations). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice.

- Settings scroll follows focus 2026-12-27
  (watchdog): reopening started at the top row and
  the fit shrinks rows to the screen, but at the fit
  floor on a short screen rows still overflow, and
  the scroll never followed keyboard or pad focus,
  so stepping to Close landed on a button below the
  fold. follow_focus on the one scroll now; pin in
  test_empire, red before green, overflow scroll as
  positive control. 22 of 23 suites green, zero
  script errors; eyes title portrait and battle
  landscape, every row plus Save, Reset, and Close
  visible (renders all six hosts both orientations).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition
  6 FAIL (den fight/respawn/preview, march chip);
  main front owns that slice.

- Target brackets settle square 2026-12-27
  (watchdog): every other marker settles to rest
  under Reduce motion (actor ring scale, chevron,
  objective beacon, cache beacons), but the target
  brackets only stopped advancing, so toggling the
  row mid-fight froze them at whatever angle it
  caught, corners off the hex. bracket_angle settles
  square under the row, junk rests square, row off
  keeps spinning. Pin in test_battle_slice, red
  before green, row-off spin as positive control.
  22 of 23 suites green, zero script errors (2,787
  PASS); eyes title portrait and battle landscape,
  every row plus Save, Reset, and Close visible
  (renders all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition
  6 FAIL (den fight/respawn/preview, march chip);
  main front owns that slice.

- Map ambient settles under Reduce motion
  2026-12-27 (watchdog): markers settled and farm
  ambient settled, but map ambient never read the
  row, so fog puffs kept wandering and the resting
  warband kept glancing and shifting weight under
  Reduce motion. fog_drift and warband_idle_pose
  pay the row now, expedition passes live truth:
  puffs park on their hex, glance rests square.
  Defender patrol is guard truth and keeps pacing,
  like farm chores. Pin in test_expedition,
  unreduced drift and patrol as positive controls.
  22 of 23 suites green, zero script errors (2,788
  PASS); eyes map portrait and battle landscape,
  every row plus Save, Reset, and Close visible
  (renders all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition
  6 FAIL (den fight/respawn/preview, march chip);
  main front owns that slice.

- Stun wobble settles under Reduce motion
  2026-12-27 (watchdog): stars, net window, stress
  tremble, and capture thrash settled, but the
  standing stunned body kept swaying and its head
  kept nodding under the row. stun_wobble_pose pays
  the row now, _process reads it: roll rests exact,
  head holds its droop still so stunned reads.
  Pin in test_animation, red before green, row-off
  sway as positive control. 22 of 23 suites green,
  zero script errors (2,789 PASS); eyes title
  portrait and battle landscape, every row plus
  Save, Reset, and Close visible (renders all six
  hosts both orientations). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 1. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice.

- Head tell settles under Reduce motion
  2026-12-27 (watchdog): status and trait tells
  rested under the row, but the head tell's idle
  pulse never read it, so throat, sac, coil, and
  crackle kept swelling and spinning forever.
  head_tell_pose pays the row now, _process passes
  live truth: idle pose holds one rest read at any
  time, spin rests even on the strike, posture and
  strike jaw and swell still read. Pin in
  test_animation, red before green, row-off pulse
  as positive control. 22 of 23 suites green, zero
  script errors (2,790 PASS); eyes title portrait
  and battle landscape, every row plus Save, Reset,
  and Close visible (renders all six hosts both
  orientations). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 1.
  Baseline red unchanged, not this slice:
  test_expedition 6 FAIL (den fight/respawn/preview,
  march chip); main front owns that slice.

- Stun and victory eyes settle under Reduce motion
  2026-12-27 (watchdog): body wobble, stars, net
  window, and victory hop settled, but the eyes kept
  fluttering half-lidded and pulsing their squint
  through the row. eye_open pays the row now,
  _process passes live truth: half-lidded and squint
  hold steady, idle blink is world life and keeps
  blinking. Pin in test_animation, red before green,
  row-off flutter as positive control. 22 of 23
  suites green, zero script errors (2,791 PASS);
  eyes title portrait and battle landscape, every
  row plus Save, Reset, and Close visible (renders
  all six hosts both orientations). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition
  6 FAIL (den fight/respawn/preview, march chip);
  main front owns that slice.

- Consumer audit sweep 2026-12-27 (watchdog): every
  row re-walked end to end, no dead consumer left
  headless. SFX/music gains, sensitivity pan/pinch/
  wheel/card, camera distance farm/map/fight,
  quality bodies plus avatar, frame cap, vibration
  gate, air under the Reduce motion cap, and every
  live motion beat settles (world-life breathing,
  work chores, and guard patrols stay by law).
  Ally-answer pose has no live caller; parked, not
  gated as decoration. 22 of 23 suites green, zero
  script errors (2,791 PASS); eyes all six hosts
  both orientations, every row plus Save, Reset,
  and Close visible. No code change this sweep;
  phone verdict closes item 1. Baseline red
  unchanged, not this slice: test_expedition
  6 FAIL (den fight/respawn/preview, march chip);
  main front owns that slice and the pipe.

## 2. Title and first minute

- Title standard composition, footer doors, build
  number. Phone verdict both orientations.
- New Game intro explains loop, lands farm. Continue
  lands farm. Confirm replace empire.
- Intro actually shows 2026-12-27 (watchdog): item 1
  consumer sweep closed headless, so item 2 audit.
  The intro label carried no wrap width, so its
  unwrapped line blew the panel up and the fit sweep
  shrank it off screen: New Game dimmed the title and
  showed nothing. Wrap width set like the compliance
  body, words restated to the locked start (you and
  one creature, four plots; it promised three), the
  confirm it replaces no longer peeks out behind it,
  landscape panel rides wider so To the Farm fits the
  short canvas whole. Pins in test_layout, red before
  green; render tool tools/intro_render.gd. 22 of 23
  suites green, zero script errors (2,765 PASS); eyes
  intro both orientations, words and button whole.
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 2. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main front
  owns that slice and the pipe.
- Farm first minute: one creature and you visible, four
  plots, plain bar Sow/Kitchen/Creatures/Menu,
  objective one line, no unexplained words.
- Your creature stands with you 2026-12-27 (watchdog):
  only workers had farm bodies, so the starter never
  stood on the farm at all. Squad creatures now idle
  beside you on the path's east edge (farm_bodies pure
  table, FarmLife.squad_spot row, nobody stands twice,
  KO squad down where it waits). Pin in test_homestead,
  red before green. Farm render tool bound to the
  GameState empire like openingart (script loop added
  the scene before the autoload built it, so renders
  showed a farm with no roster) and prints roster/body
  counts. 22 of 23 suites green, zero script errors
  (2,796 PASS); eyes farm both orientations, Ember Pup
  beside you with nameplate, bar plain. INDEX
  regenerated. LANDED-HEADLESS, main front pipes, phone
  verdict closes item 2. Baseline red unchanged, not
  this slice: test_expedition 6 FAIL (den
  fight/respawn/preview, march chip); main front owns
  that slice and the pipe. Next in item 2: objective
  one line on the farm top panel (status shows tap
  instructions only; objective lives on map/dawn).
- Objective on the farm 2026-12-27 (watchdog): top
  panel now carries the objective gold under the title
  (same GameState words map and dawn read, two wrapped
  lines reserved), status one plain cream line under it,
  tap hint shortened to fit that line. Panel height
  unchanged. Pins in test_homestead, red before green.
  22 of 23 suites green, zero script errors (2,798
  PASS); eyes farm both orientations, objective and
  hint whole, Ember Pup beside you, bar plain. INDEX
  regenerated. LANDED-HEADLESS, main front pipes, phone
  verdict closes item 2. Baseline red unchanged, not
  this slice: test_expedition 6 FAIL (den fight/
  respawn/preview, march chip); main front owns that
  slice and the pipe. Next in item 2: title doors and
  build number audit, both orientations.
- Title doors and build number 2026-12-27 (watchdog):
  doors audit clean (Continue 340 font 28, New Game
  and Settings 340 font 23 one stack, footer Privacy
  Policy / Terms of Use / Credits / Dev News 152x44
  font 17 inside the frame, build v0.1.0 bottom right
  from the one version source project.godot, Dev News
  reads the same). The audit render found the real
  bug under it: safe-area clamp moved each control
  alone, so an inset taller than the menu stack
  aligned both menu bottoms to the safe edge and
  Settings vanished under New Game. Clamp now shifts
  one edge group together by its worst visible
  intrusion, hidden panels ride the same shift, a
  rect too big for the safe area does not move on
  that axis. Render instrument named too: xvfb screen
  must match the window or the clamp reads a window
  taller than the screen; tools/title_render.gd
  prints every door rect and the build label. Pins
  in test_layout, red before green, no-inset positive
  control, Continue pinned through a fake save written
  only when no real save exists and removed after.
  22 of 23 suites green, zero script errors (2,803
  PASS); eyes title both orientations, stack and
  footer whole, build number readable. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 2. Baseline red unchanged,
  not this slice: test_expedition 6 FAIL (den fight/
  respawn/preview, march chip); main front owns that
  slice and the pipe. Next: item 3 farm by hand audit,
  walk actor and tap-plot tend first.

## 3. Farm by hand (Stage 0)

- Walk actor tap ground, tap plot tends on arrival.
  Pinch zoom, drag pan, tap never fights camera.
- Panels own the ground 2026-12-27 (watchdog):
  Settings refused taps behind it, Kitchen/report
  refused the tap only, and the Menu refused
  nothing, so a ground tap with the Menu open
  walked or tended behind it and a drag panned
  behind Kitchen/report. One guard covers tap,
  drag, and pinch for all four panels; a touch
  release still clears its track so a panel opening
  mid-touch leaves no stale finger. Pins in
  test_homestead, red before green, closed panel
  positive control. 22 of 23 suites green, zero
  script errors (2,775 PASS); eyes farm both
  orientations, objective and hint whole, Ember
  Pup beside you, bar plain. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 3. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice
  and the pipe. Next in item 3: till/sow/water/
  harvest states and locked-plot clear audit.
- Locked gate in core 2026-12-27 (watchdog): till
  refused locked land and the screen cleared it for
  2 wood, but sow, water, and harvest never read the
  lock, so a forced or saved state farmed locked land
  and harvest unlocked it free. Clearing is core truth
  now (clear_plot, CLEAR_WOOD_COST, pays once, locked
  only, junk refuses); sow/water/harvest refuse locked
  like till; the screen only says what happened and
  names the price from the one constant. Pins in
  test_homestead, red before green (7 FAIL), cleared
  plot tills as positive control. 22 of 23 suites
  green, zero script errors (2,790 PASS); eyes farm
  both orientations, locked grass distinct from bare
  soil, objective and bar whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 3. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice
  and the pipe. Next in item 3: Kitchen recipes
  have/need, queue, collect eggs audit.
- Eggs by hand 2026-12-27 (watchdog): Kitchen rows,
  have/need, queue, and refresh audit clean; eggs
  waited in the nests with no player caller, only
  workers collected, so omelet and elixir starved
  until automation. Tap the coop or run, walk in,
  one press gathers every nest through the core
  collect gate; empty nests say so; hint names the
  coop. Pins in test_homestead, red before green.
  22 of 23 suites green, zero script errors (2,825
  PASS); eyes farm both orientations, coop and hens
  and Kitchen bar whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 3. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice
  and the pipe. Next in item 3: Sleep new day feeds
  everyone, report plain audit.
- Night report owns the morning 2026-12-27
  (watchdog): Sleep feeds everyone and the report
  reads plain, but the bar and Menu stayed live
  behind it on farm and map, so a second Sleep or
  End Day could end another day under the report,
  and Back dismissed it without the dawn banner
  Morning fires. One dismissal seam per host now:
  doors refuse while the report stands, Morning,
  Back, and map outside tap all fire dawn once.
  Eyes found Morning clipped under the bottom bar
  in landscape on both hosts and map Morning plain
  black off-scheme; landscape panels end above the
  bar, Morning anchors bottom in scheme both hosts.
  Pins in test_homestead and test_expedition, red
  before green, closed-report positive controls;
  render tool tools/report_render.gd. 22 of 23
  suites green, zero script errors (2,834 PASS);
  eyes report farm and map both orientations,
  words and Morning whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 3. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice
  and the pipe. Next in item 3: long night report
  fits or scrolls at full roster, then farm growth
  gates audit.
- Long night report scrolls 2026-12-27 (watchdog):
  a full roster writes a line per bonded, hungry,
  and rested creature plus raids, respawns, and
  wakes into one fixed label, so the tail clipped
  unseen on both hosts. The words now scroll in
  the fat-scrollbar gutter Settings uses, Morning
  stays below outside the scroll, a short report
  shows no bar, and each morning starts at the
  top. Pins in test_homestead and test_expedition,
  red before green; the farm anchor pin now reads
  the scroll that carries the full-width anchor.
  22 of 23 suites green, zero script errors (2,838
  PASS); eyes long report farm and map both
  orientations, tail reached in landscape, short
  report bar-free. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 3. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice
  and the pipe. Next in item 3: farm growth gates
  audit (coop/hens, mill, oven earned, starter
  food math).
- Locked land eats no coverage 2026-12-27
  (watchdog): Briar and Mire rounds covered the first
  plots by index, locked ones included, so clearing
  the far row first paid wood for land no worker round
  reached until the rows between cleared too. Rounds
  now cover the first covered count of unlocked plots;
  locked pads between are nobody's work. Pins in
  test_homestead, red before green, starter plots as
  positive control. 22 of 23 suites green, zero script
  errors; eyes farm both orientations, objective and
  bar whole, Ember Pup beside you. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 3. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice
  and the pipe. Next in item 3: coop/mill/oven earn
  costs and starter food math; earn costs are
  Micheal lock 4 in docs/PROGRESSION.md, not invented
  here.
- Starter food math honest 2026-12-27 (watchdog):
  coop, mill, and oven are all day-one with no earn
  gate in code; their earn costs stay Micheal lock 4,
  not invented here. The starter-math pin was faking
  its stage, force-unlocking plots 5-8 to make the
  doc's 8-plot, 10-bread claim pass. As shipped (four
  unlocked plots, four hens) bread alone lands 4 to 8
  a cycle, 5 average; bread plus omelets through the
  one oven lands 10 to 12 meals, so a squad of 4 plus
  5 workers eating 9 is fed on eggs as much as wheat.
  Night one the starter eats an omelet before any
  harvest. Pin rewritten on the shipped state, locked
  plot tend refusal as control; stale math words fixed
  in src/homestead.gd, docs/FARM.md, docs/DESIGN.md.
  22 of 23 suites green, zero script errors (2,845
  PASS); eyes farm both orientations, coop, hens,
  mill, oven, objective, and bar whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 3. Baseline red unchanged,
  not this slice: test_expedition 6 FAIL (den fight/
  respawn/preview, march chip); main front owns that
  slice and the pipe. Next: item 4 map fog and march
  audit; farm growth gates wait on lock 4.
- Till, sow, water, harvest readable states. Locked
  plots clear with wood, core truth.
- Kitchen recipes have/need, queue, collect eggs.
- Sleep: new day feeds everyone, report plain.
- Farm growth gates: coop/hens, mill, oven earned
  with wood/stone, empty pads purposeful. Starter
  food math honest at each stage.

## 4. Map and exploration (Stage 0-1)

- Road walked is road seen 2026-12-27 (watchdog):
  move_to revealed only the destination, so one long
  march left the middle of its own road in fog. Core
  now reveals along every hex stepped on; country off
  the road stays fogged, a refused march reveals
  nothing. Pins in test_expedition, red before green;
  render tool tools/marchfog_render.gd. 22 of 23
  suites green, zero script errors (2,848 PASS); eyes
  map both orientations, explored corridor continuous
  home to Old Farmstead, fog beyond. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 4. Baseline red unchanged,
  not this slice: test_expedition 6 FAIL (den fight/
  respawn/preview, march chip); main front owns that
  slice and the pipe. Next in item 4: caches stepped
  on mid-march (eyes saw wood/fiber beacons on the
  walked road, uncollected; only the destination
  pays), then march preview and pinch audit.
- Road walked is road gathered 2026-12-27
  (watchdog): move_to collected only the destination
  cache, so a cache stepped on mid-march stood
  beaconed and uncollected behind the warband. Core
  now gathers every cache on the walked path, once
  ever, and the arrival words name the finds grouped
  (Found +4 Wood, +2 Fiber) through MarchChip.
  Pins in test_expedition, red before green, re-walk
  and refused march as controls; render tool
  tools/marchfog_render.gd now marches through the
  real confirm door. 22 of 23 suites green, zero
  script errors (2,853 PASS); eyes map both
  orientations, arrival words whole, Wood 2 in the
  bar, off-road caches still beaconed. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 4. Baseline red unchanged,
  not this slice: test_expedition 6 FAIL (den fight/
  respawn/preview, march chip); main front owns that
  slice and the pipe. Next in item 4: march preview
  and pinch audit.
- Preview reaches where it promises 2026-12-27
  (watchdog): march preview and pinch audit. Pinch
  clean (two raw touches zoom, drag saturates, chip
  re-anchors per frame). Preview was not: dots pool
  48 at 0.45 spacing, so a march past about 22 hexes
  ran out of dots and the dotted road stopped short
  of the destination, a full 30-move day included.
  Spacing now widens to fit the pool cap, short
  marches keep authored spacing, last dot stands on
  the destination hex. Pins in test_maplove, red
  before green, short preview as positive control;
  render tool tools/marchpreview_render.gd. 22 of 23
  suites green, zero script errors (2,856 PASS);
  eyes landscape whole road ring to ring, portrait
  dots unbroken across frame, chip reads 30. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 4. Baseline red unchanged,
  not this slice: test_expedition 6 FAIL (den fight/
  respawn/preview, march chip); main front owns that
  slice and the pipe. Next in item 4: caches and
  nodes readable audit (den, farmstead, sawmill,
  mine, stronghold, Spire horizon).
- One hex, one landmark 2026-12-27 (watchdog):
  caches and nodes readable audit, every kind
  rendered explored both orientations (render tool
  tools/nodes_render.gd). Den, farmstead, sawmill,
  and stronghold read clean; mine and Spire did not:
  cache_at spawned a Wood cache on the Crag Mine
  and Astral Spire hexes themselves (stone on Squall
  Den, fiber on Crag Den), chest inside the
  structure, beacon over the node name and icon.
  Node specs are one const table now, read by
  _build_map and cache_at, and no cache spawns on a
  node hex. Pin in test_cachelove, red before green,
  road cache as positive control. 22 of 23 suites
  green, zero script errors (2,857 PASS); eyes mine
  and Spire both orientations after, names and icons
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 4.
  Baseline red unchanged, not this slice:
  test_expedition 6 FAIL (den fight/respawn/preview,
  march chip); main front owns that slice and the
  pipe. Next in item 4: empty den and sealed Spire
  state tells on the map (defender absence and dim
  crystal are the only reads), then Spire horizon
  against the fog law.
- Empty and sealed say so 2026-12-27 (watchdog):
  empty den and sealed Spire state tells. The missing
  defender and dim crystal were the only reads; name
  and icon never changed, so both places looked live
  at map zoom. Plain state line under the name now
  (Empty - wild back in N days / tomorrow; Sealed -
  claim both strongholds), icon dimmed, stocked and
  open nodes carry neither. One pure read in
  map_structures, same fog gate as the structure.
  Pins in test_maplove, red before green, stocked/open
  positive controls; render tool nodes_render state
  shots. 22 of 23 suites green, zero script errors
  (2,868 PASS); eyes empty den and sealed Spire both
  orientations, words whole (Spire line crossed by
  the neighboring fiber cache beacon, pre-existing
  label priority). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 4. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice
  and the pipe. Next in item 4: Spire horizon against
  the fog law (destination visible, nothing
  unexplored shows).
- Spire on the horizon 2026-12-27 (watchdog): Spire
  horizon against the fog law. The painted plate
  Spire sits behind the fog field in the live frame
  both orientations, so the destination was invisible
  until its ground explored. A gated horizon
  silhouette now stands east at screen right, base
  melted into mist, dim sealed and bright open, no
  name, icon, state, defender, or ground with it;
  exploring its ground or panning east past it hides
  it and the real structure takes over. Gate and
  tint pure in map_structures, pins in test_maplove,
  red before green, pan and explore controls. 22 of
  23 suites green, zero script errors (2,879 PASS);
  eyes map home both orientations, crystal in mist
  clear of card, compass, and guide words. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 4. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice and the pipe. Next: item 5
  fight by hand audit (edge starts, CT bar, plain
  Move then Act); item 4 phone verdict still owed.
- 200x200 filled then fogged, reveal tight radius 3
  ragged, nothing unexplored shows.
- March by hand, move points, terrain cost, path
  preview plain. Drag looks, tap marches, pinch
  never marches.
- Goodies worth finding: caches glint explored,
  richer finds HoMM style, density tuned by play.
- Nodes readable: den, farmstead, sawmill, mine,
  stronghold, Spire destination visible horizon.

## 5. Fight by hand (Stage 1)

- Blue tiles tell the truth 2026-12-27 (watchdog):
  item 5 audit, edge starts and CT strip clean (you
  plus squad x0-2, wilds x20-21 on the 22x20 field,
  strip actor from the core clock). Move tiles were
  not: _refresh painted reachable blue for any actor,
  so wild turn, Auto, and after your hand move all
  promised a walk tap refuses. One gate in
  battle_read (move_tiles_shown) now paints only
  while the tap can fire: your actor, by hand, not
  yet moved. Pins in test_battle_read, red before
  green, unmoved actor as positive control; render
  tool tools/movetiles_render.gd. 22 of 23 suites
  green, zero script errors (2,885 PASS); eyes both
  orientations, tiles unmoved, gone after the move,
  Head/Tail/Wait still live. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 5. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice
  and the pipe. Next in item 5: Head/Tail/Net/Wait
  plain-words and poise/stun-before-death audit.
- Siphon pays the filling-hit law 2026-12-27
  (watchdog): Head/Tail/Net/Wait words audit, Net and
  Wait plain, Head/Tail why from core. Siphon was the
  hole: it fills poise but its drain could kill on
  the filling hit, the squad could drain a stunned
  wild on its own, and no tail break (Club included)
  reached act(), so the poise-break beat never fired
  for a tail. Drain caps at 1 HP on the break and
  heals only what landed, poise respects stun gate
  and window like Head/Club, squad Siphon waits over
  a stunned wild unless tapped by name, tail result
  carries damage/broke/target_down, why reads drain
  poisoned, +poise (longer wording clipped both
  orientations, eyes caught it). Pins in
  test_capturemath, red before green, tapped drain
  as positive control; render tool
  tools/siphonwhy_render.gd. 22 of 23 suites green,
  zero script errors (2,890 PASS); eyes both
  orientations, Tail why whole, Net says stun first.
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 5. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice and the pipe. Next in item
  5: Head why clips its poise number in portrait
  (poison stacks, reach 3, 9 dmg, number cut), then
  damage/poise/matchup card numbers audit.
- Why holds both lines 2026-12-27 (watchdog): the
  clip was not portrait-only and not Head-only. The
  longest whys wrap to two lines (Ram numbers, Smoke
  Veil reach) but the why area held one: font height
  23 plus spacing 3 needs 52px for two lines, area
  was 46 portrait and 40 landscape, visible lines
  measured 1 of 2 both orientations, so the poise
  number and the reach word vanished. One pure spec
  now (BattleRead.why_fit, read by dress and layout):
  area 50/43px, spacing -2, fonts and card heights
  unchanged. Pins in test_battle_read, red before
  green; render tool tools/whyfit_render.gd prints
  line metrics. 22 of 23 suites green, zero script
  errors (2,895 PASS); eyes both orientations, Ram
  +34 poise, Smoke Veil reach 3, and Bile Spit +24
  poise whole, no title collision. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 5. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice and the pipe. Next in item
  5: damage/poise/matchup card numbers audit.
- Card numbers tell the truth 2026-12-27
  (watchdog): damage/poise/matchup card audit.
  The card and Head why promised raw damage_preview
  numbers: no matchup word, shield absorption, veil
  miss, filling-hit cap, and gated/stunned poise
  all invisible, so the printed hit was not the hit
  that landed. One core read now (battle.head_preview:
  matchup, veil, cap, shield, effective poise),
  card and both why lines read it, dominant named
  on the card, strong/weak/even plain. Eyes caught
  the longer preview overflowing the panel both
  orientations; card wraps whole in a taller panel,
  landscape label uses the wide panel. Pins in
  test_battle_read, red before green, preview equals
  the head_attack that follows in six cases; render
  tool tools/cardnumbers_render.gd. 22 of 23 suites
  green, zero script errors (2,921 PASS); eyes both
  orientations, card and why whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 5. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice and the pipe. Next in item
  5: no gambits, no Auto before first capture audit.

- First capture says what it earned 2026-12-27
  (watchdog): no-gambits/no-Auto audit. Battle gate
  held (buttons hidden, Auto off, row reflows, pause
  clean, editor unreachable), but the roster card
  named Gambits as a bare "0 lines" with no earn
  source, the unlock itself was silent (buttons just
  appeared next fight), the gate comment claimed a
  demo exception the code never paid, and watch mode
  ran Auto with its door hidden. Card now reads
  "Gambits: capture your first creature" while locked
  (one pure read in battle_read, singular fixed),
  first-capture victory reads "Captured N. Gambits
  and Auto unlocked." (locked-at-start remembered, so
  resolve order cannot eat it; later captures and
  defeat unchanged), gate comment tells the
  fail-closed truth, watch mode unhides both doors
  and reflows. Pins in test_battle_read, red before
  green; render tool tools/firstcapture_render.gd.
  22 of 23 suites green, zero script errors (2,931
  PASS); eyes locked card and unlock victory both
  orientations, words whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 5. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice
  and the pipe. Next: item 6 first capture, workers,
  gambits (catalog earn ladder is Micheal lock 1;
  audit what unlocks day-one at first capture).


- You plus one creature edge starts, 22x20 field, you net, terrain height matters,
  blue move red attack, single CT bar.
- Move then Act, Head/Tail/Keep/Net/Wait plain.
  Poise break stuns, filling hit cannot kill, Net
  sure capture. Not meant to win them all.
- Bold stat identity, species base, wild roll.
  Damage, poise, matchup numbers readable card.
- No gambits, no Auto before first capture.

## 6. First capture, workers, gambits (Stage 1)

- Workers earned at every door 2026-12-27
  (watchdog): item 6 audit, catalog ladder still
  Micheal lock 1 so no invented gates. The worker
  gate (FB-21) lived only on the farm bulk button:
  the roster Squad / Work toggle assigned the sole
  starter to work day one, and core assign_to_work
  accepted it. One earn read now (workers_unlocked,
  same first capture as gambits/Auto), core refuses
  before it, farm bulk reads the same read, roster
  toggle says Capture to work while locked and
  Squad / Work after (recall of a posted worker
  always open). Pins in test_empire, red before
  green, capture and codex-only positive controls;
  one stale recall setup that used a day-one worker
  now carries a past capture. Render tool
  tools/workgate_render.gd. 22 of 23 suites green,
  zero script errors (2,936 PASS); eyes locked and
  unlocked both orientations, words whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 6. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice and the pipe. Next in item
  6: worker job/hungry-half/recall words audit.

- Worker words tell the truth 2026-12-27
  (watchdog): job/hungry-half/recall audit. The card
  state word printed raw job ids ("working the
  haul_mine"), hungry said nothing about half work,
  the toggle "Squad / Work" never named the tap it
  makes, the farm bulk recall hid that it recalls
  everyone, and the assign log printed the raw id.
  State word now names the job plain (Haul and Mine,
  Guard and Hunt, Water and Brew), hungry reads
  "hungry, half work" on a post and "hungry, slower"
  marching, toggle reads Send to work / Recall to
  squad (Capture to work while locked), farm button
  Recall all workers, log uses display_name. Eyes
  caught the longer sub line clipping both
  orientations: measured shrink-to-fit on that line
  (roster.fit_font_size, worst species plus Guard
  and Hunt fits portrait and landscape zones whole,
  short lines keep full size), separators tightened.
  Pins in test_empire and test_animation, red before
  green; render tool tools/workwords_render.gd.
  22 of 23 suites green, zero script errors (2,943
  PASS); eyes landscape whole, portrait measured
  whole (xvfb safe-area clamp parks Settings/Map
  over the banner in renders, pre-existing, same in
  workgate render; phone verdict decides). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 6. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice and the pipe. Next in item
  6: claimed nodes daily pay/raids/Fang guard words
  audit.

- Node pay and watch reach the chip 2026-12-27
  (watchdog): claimed nodes audit. Daily pay amounts
  and guard state lived only in core node_preview
  words no surface showed; the chip said bare Yours /
  Raided / Wild held, the night report told a player
  whose nodes stood raided to claim the farmstead,
  sawmill and mine, and yields printed raw lowercase
  ids. Chip state now carries the facts short
  (Unguarded / Guarded / Wild held plus pay per day
  in display names, Raided pays nothing), long states
  shrink to fit the pinned strip; night report empty
  pay splits no-claims from all-raided, yields read
  display names, raid line names the lost pay and the
  Fang guard fix; preview teaches nightly raid, one
  guard rank one node, and raid return after win-back.
  Pins in test_empire, red before green; render tool
  tools/nodewords_render.gd. 22 of 23 suites green,
  zero script errors (2,953 PASS); eyes chip both
  orientations, longest state whole two lines. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 6. Baseline red
  unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main
  front owns that slice and the pipe. Next in item
  6: bond feeding favorites / XP levels 1-10 words
  audit.

- Bond caps, growth words reach the player
  2026-12-27 (watchdog): bond/XP audit. Nightly feeding
  grew bond past full (7/3 on the card) and a full
  creature ate its favorite every night for nothing;
  level and XP lived only in core, no surface named
  them, victory swallowed the XP and level-ups core
  paid, max level banked an XP pile in the save, and
  the night report printed the favorite meal raw.
  Bond caps at 3 now, full eats plain first so the
  favorite survives for fusion or kin still bonding,
  favorite-only still feeds with no Bond +1 claimed,
  legacy bond clamps. One pure growth read on the card
  (Lv, XP toward next, bond or bond full, junk
  clamped); victory and defeat name squad XP and level
  ups; award_xp clamps and banks nothing at cap; meal
  reads display name. Eyes caught the XP line hiding
  under the Return button (panel grown, words whole
  above it) and the card sub clipping landscape on
  entry (fit measured the stale portrait card width;
  authored width by orientation now). Pins in
  test_homestead, test_battle_read, test_expedition,
  red before green; render tool
  tools/growthwords_render.gd. 22 of 23 suites green,
  zero script errors (2,966 PASS); eyes card and
  victory both orientations, words whole (portrait
  card Settings/Map overlay in xvfb renders,
  pre-existing; phone verdict decides). INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 6. Baseline red unchanged,
  not this slice: test_expedition 6 FAIL (den
  fight/respawn/preview, march chip); main front owns
  that slice and the pipe. Next: item 7 fusion and
  feeding engine audit (lab preview exact, meal picks
  dominant, part picker, cost have/need).

- Capture joins roster, gambits and Auto unlock.
  FFXII lines ON/OFF reorder, compound AND/NOT.
  Catalog earn ladder: Micheal lock pending. Player gambits/automation later, earned, not day one. Tier 1 top best, starter Tier 4, fusion climbs 4 to 1.
- Workers by bloodline job, honest spots, hungry
  half work never die, recall plain.
- Claimed nodes pay daily, raids, Fang guarding.
- Bond feeding favorites, XP levels 1-10.

## 7. Fusion and feeding engine (Stage 2-3)

- Part picker reaches the lab 2026-12-27
  (watchdog): item 7 audit. Core chose parts, the lab
  only pictured them: sockets were mouse-blind chips,
  no tap could swap a slot, and the real fuse never
  carried a part choice, so preview exactness rested
  on defaults nobody picked. Sockets are doors now,
  tap swaps that slot to the other parent's part,
  preview and confirm both pay the choice, a refused
  combo keeps showing the chosen parts with the core
  rule in words so tapping back recovers. Eyes caught
  the status overflowing behind sockets and doors
  with costs clipped both orientations: stats print
  once with their change, status gets the empty band
  portrait and the full width landscape, sockets sit
  above the parent doors. Demo pair no longer prices
  against the real empire once the save loads; one
  parents-in-roster gate pays preview, pantry, Stored
  list, and fuse. Pins in test_fusion, red before
  green, swap-back and tap-back recovery as positive
  controls; render tool tools/partpicker_render.gd.
  22 of 23 suites green, zero script errors; eyes
  legal both orientations and refused portrait, words
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 7. Baseline
  red unchanged, not this slice: test_expedition
  6 FAIL (den fight/respawn/preview, march chip);
  main front owns that slice and the pipe. Next in
  item 7: second bloodline and trait choice audit
  (both still auto-picked by the meal side).

- Second and trait doors reach the lab 2026-12-27
  (watchdog): second/trait audit. Core always took
  both choices, the lab auto-picked them by meal side:
  a second bloodline carried by the other parent was
  unreachable, the non-meal trait and keeping no trait
  were unreachable, and the real fuse never carried a
  second choice at all. Second and Trait doors now sit
  above the part sockets, tap cycles the legal options
  (other parent's dominant then its second; each
  parent's trait then none), preview and fuse both pay
  the choice, meal or parent change clears it so a
  stale pick cannot price a new pair. Status teaches
  the doors. Pins in test_fusion, red before green,
  cycle-back as positive control; render tool
  tools/choicepicker_render.gd. 22 of 23 suites green,
  zero script errors (2,976 PASS); eyes landscape
  whole, portrait doors whole in anchor rects (xvfb
  safe-area clamp parks the parent row over them,
  pre-existing in the partpicker baseline render;
  phone verdict decides). INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 7. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice
  and the pipe. Next in item 7: look genome and card
  lineage words audit.

- Parents reach the card 2026-12-27 (watchdog):
  look genome and card lineage audit. Parents lived
  only as lineage ids on the child and codex rows no
  surface showed, so a fusion's history vanished at
  confirm; and look.pattern named the other parent's
  dominant while the body bleeds the chosen second,
  so picking the other parent's second made the
  genome lie. Card carries a third bottom line now
  (Parents named from the codex, ancestry species
  cover a missing row, unresolved stays honest,
  no parents reads first of its line; three lines
  fit-shrunk in the band two held, eyes caught the
  gambit line riding the frame ornament, band moved
  up). Pattern pays the chosen second, default
  unchanged. Pins in test_battle_read and
  test_fusion, red before green; render tool
  tools/lineagewords_render.gd. 22 of 23 suites
  green, zero script errors (2,984 PASS); eyes both
  orientations, parents, signature, and gambit lines
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 7. Baseline
  red unchanged, not this slice: test_expedition
  6 FAIL (den fight/respawn/preview, march chip);
  main front owns that slice and the pipe. Next in
  item 7: look genome body consumption audit
  (posture, skin, ear, and tail-tip fields still
  unread by the body).

- Genome reaches the body 2026-12-27 (watchdog): look
  genome body consumption audit. Posture, skin, ear and
  tail-tip fields were written at fusion and read by
  nobody; the body wore the dominant species coat and
  feature pure, so order of parents changed stats and
  parts but not the graft. Body consumes the genome now:
  posture species sets the plan and keeps its signature
  feature, skin species sets coat pattern, color and tint
  blend, ear source grafts its ear shape in its coat color
  (replacing an ear feature, never doubling it; ear none
  grafts nothing), tail tip names the tail built. No
  genome reads as own species throughout, wild and pure
  unchanged. Pins in test_skins, red before green,
  same-species genome as positive control; render tool
  tools/genomebody_render.gd, real fuse both meal orders
  beside both parents. 22 of 23 suites green, zero script
  errors (2,936 PASS); eyes both orientations, thorn ears
  and dapple on the kiln child, flame ears and freckle on
  the briar child. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 7. Baseline
  red unchanged, not this slice: test_expedition 6 FAIL
  (den fight/respawn/preview, march chip); main front owns
  that slice and the pipe. Next in item 7: tier-up,
  signatures and forbidden core gate audit.

- Forbidden Core pays first obtain only 2026-12-27
  (watchdog): tier-up, signatures and forbidden core
  gate audit. Core charged whenever the dominant
  parent lacked the signature, so a child whose other
  parent already carried Blood Furnace paid a second
  Heirloom Core, and the same child priced differently
  by which meal led. Either parent carrying it now
  waives the Core; neither carrying still pays one.
  Lab preview names FORBIDDEN before confirming (card
  and reveal already did) and states the gate in plain
  words both ways; landscape status box grew 40px so
  the seventh line reads whole. Pins in test_fusion,
  red before green, leader-carries and neither-carries
  as controls; render tool tools/coregate_render.gd.
  22 of 23 suites green, zero script errors (2,994
  PASS, 6 baseline FAIL); eyes landscape whole,
  portrait FORBIDDEN whole with the Core line behind
  the doors under the xvfb safe-area clamp,
  pre-existing in the choicepicker baseline render;
  phone verdict decides. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 7. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice
  and the pipe. Next in item 7: squad cap grows with
  strongholds audit.

- Squad cap is one truth 2026-12-27 (watchdog): squad
  cap grows with strongholds audit. Cap lived only in
  battle_roster: the map warband file showed six marching
  at cap four, benched creatures past the cap still earned
  fight XP, and claiming a stronghold never named the
  growth. marching_squad() in core now feeds battle, XP
  and the warband file; stronghold claim pays squad_cap
  in rewards and the takeover panel reads it as a state
  line (Squad grows: 5 march now), never an item row.
  Pins in test_empire and test_openingart, red before
  green; render tool tools/squadcap_render.gd. 22 of 23
  suites green, zero script errors; eyes both
  orientations, growth line and Core row whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes, phone
  verdict closes item 7. Baseline red unchanged, not this
  slice: test_expedition 6 FAIL (den fight/respawn/
  preview, march chip); main front owns that slice and
  the pipe. Item 7 checklist below now fully audited;
  next is item 8 conquest and automation audit.

- Lab parents to result preview exact, meal picks
  dominant, part picker, cost have/need.
- Look genome: parts, pattern bleed, forbidden gold,
  signature aura. Card lineage.
- Tier up stats identity, signatures all 21 fight
  truth, forbidden cores gate first obtain.
- Squad cap grows strongholds.

## 8. Conquest and automation (Stage 2-3)

- Warlord squads read distinct 2026-12-27
  (watchdog): item 8 audit opens. Both strongholds
  previewed identical ("Three warlord beasts") and the
  march chip said only Warlords, so the counter-squad
  plan the design asks for was unreadable before the
  march; preview words alone are a dead surface (chip
  shows only den previews). Chip state now names the
  squad (Winged venom / Plated artillery, Spire pays
  its ascension squad), preview words teach the
  synergy (early strike and double poison ticks;
  rams and ember, hard to shake). Hybrids also paid
  flat base stats: a Shell warlord guarded like a Gale.
  Stats now pay dominant bloodline shape and species
  lean with tier scale on top, species carried for the
  body; Speed still never scales. Synergies verified
  active in battle (aerial+venom, heavy) as positive
  control. Pins in test_expedition, red before green;
  render tool tools/warlordwords_render.gd. 22 of 23
  suites green, zero script errors (3,006 PASS); eyes
  portrait swarm and landscape wall, squad state
  whole (chip title ellipsizes, pre-existing, map
  label whole). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Baseline red unchanged, not this slice:
  test_expedition 6 FAIL (den fight/respawn/preview,
  march chip); main front owns that slice and the
  pipe. Next in item 8: Spire gate bypass audit
  (resolve below can_fight) and patrol earn lock.

- Spire gate lives in core 2026-12-27 (watchdog):
  Spire gate bypass audit. can_fight sealed the Spire,
  resolve_battle below it never asked: a sealed resolve
  paid catalyst, core, ascension, captures, meat and
  XP, and the same hole claimed home ground, re-paid
  claimed nodes and empty dens, and resolved fights
  from anywhere on the map. Resolve now refuses below
  can_fight with the gate's reason and pays nothing; a
  real fight starts through the gate and neither
  warband nor node moves while it runs, so the same
  gate passes at resolve. Fixtures that resolved from
  afar now stand on their node, including the den
  march, which closed the den fight/respawn baseline
  pins without touching them. Pins in test_expedition,
  red before green, one-stronghold still sealed and
  both-strongholds pays as controls; render tool
  tools/spiregate_render.gd. 22 of 23 suites green,
  zero script errors (3,015 PASS); eyes sealed chip
  both orientations, words whole (portrait map seal
  line under the Fiber cache label, pre-existing).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Baseline red
  now 4 FAIL, not this slice: test_expedition den
  preview and march chip; main front owns that slice
  and the pipe. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked).

- Empire keeps the player's choices 2026-12-27
  (watchdog): empire-runs-itself audit. A Briar resowed
  wheat over every plot, so a turnip or pepper field the
  player planted died after one harvest, and the Kiln
  cooked only bread, omelet, and roast, so skewer,
  elixir, and stew favorites could never automate and
  three bloodlines could not bond while campaigning.
  Plots remember their crop through harvest and the
  Briar resows that choice (wheat stays the no-history
  default and the out-of-seed fallback); the Kiln queues
  every favorite, scarce-ingredient meals first so they
  are not starved by the plain three. Pins in
  test_homestead, red before green, wheat default as
  positive control; render tool
  tools/empirekitchen_render.gd. 22 of 23 suites green,
  zero script errors (3,021 PASS); eyes farm both
  orientations, Meals 4, resown sprouts, workers on
  post. INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Baseline red
  unchanged, not this slice: test_expedition 4 FAIL
  (den preview, march chip); main front owns that slice
  and the pipe. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then item
  9 endgame locks.

- Haul pays coverage 2026-12-28 (watchdog):
  empire-runs-itself audit. Briar and Mire worked
  their covered plots (4 per rank), but a rank 1 Shell
  harvested all 16 ready plots, so fusion rank widened
  nothing for haul and the rank 2/3 cover-the-field
  progression was already free. Haul now harvests its
  covered plots like farm and water; rank 4 still takes
  the whole field. Pins in test_homestead, red before
  green, rank 4 as positive control; render tool
  tools/haulround_render.gd. 22 of 23 suites green,
  zero script errors (3,024 PASS); eyes farm both
  orientations, covered rows bare, far wheat standing.
  INDEX regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Baseline red unchanged,
  not this slice: test_expedition 4 FAIL (den preview,
  march chip); main front owns that slice and the pipe.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Hunt pays rank 2026-12-28 (watchdog):
  empire-runs-itself audit. Guard coverage, station
  rounds, and plot rounds all widened with job rank,
  but a Fang hunted 1 meat a day at every rank, so
  fusing a Fang widened the watch and never the hunt.
  Hunt now pays one meat per rank each day. Pin in
  test_homestead, red before green, rank 1 as positive
  control; render tool tools/huntrank_render.gd. 22 of
  23 suites green, zero script errors (3,025 PASS);
  eyes farm both orientations, Dusk Cat on post.
  INDEX regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Baseline red unchanged,
  not this slice: test_expedition 4 FAIL (den preview,
  march chip); main front owns that slice and the pipe.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Crews stack coverage 2026-12-28 (watchdog):
  empire-runs-itself audit. Every plot worker covered
  the same first plots, so a second Briar, Mire, or
  Shell on the same job did nothing the first had not
  already done that step; guard, hunt, mill, and cook
  already stacked. Same-job rounds now claim their
  plots per step and the next crewmate covers the next
  plots, so two rank 1 Briars till eight and two rank 1
  haulers harvest eight; a hungry or KO crewmate claims
  nothing, so the awake partner still covers the first
  plots. Pins in test_homestead, red before green, lone
  field as positive control; render tool
  tools/crewround_render.gd. 22 of 23 suites green,
  zero script errors (3,028 PASS); eyes farm both
  orientations, eight sprouted plots, far field bare.
  INDEX regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Baseline red unchanged,
  not this slice: test_expedition 4 FAIL (den preview,
  march chip); main front owns that slice and the pipe.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Second job has a door 2026-12-28 (watchdog):
  empire-runs-itself audit. Second bloodline job rank
  lived in core (tier minus one) with no way to pick
  it: every door assigned the dominant job only, so a
  hybrid could never fill the missing chore. The card
  toggle now cycles squad, dominant job, second job,
  recall, naming the second job on the button (Work:
  Water and Brew); pure and rankless-second creatures
  keep the plain two-state toggle. Long words shrink
  with their authored meta, or the screen scaler
  restored 30 and landscape clipped. Pins in
  test_empire, red before green, pure and rankless as
  controls; render tool tools/secondjob_render.gd.
  22 of 23 suites green, zero script errors (3,032
  PASS); eyes both orientations, toggle whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Baseline red unchanged,
  not this slice: test_expedition 4 FAIL (den preview,
  march chip); main front owns that slice and the
  pipe. Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Night runs in day order 2026-12-28 (watchdog):
  empire-runs-itself audit. End Day woke the knocked
  out and paid node yields before the farm ran the
  rest of the day, so a KO worker hunted, tilled, and
  cooked retroactively the night it woke, and tonight's
  farmstead seed could sow before it landed. Farm
  remainder runs first now, then nodes pay, dens
  refill, and the KO wake for tomorrow; feeding still
  last, so meals cooked that day are eaten that night.
  Morning report also wakes a worker to its post
  ("returns to work"), not the squad. Pins in
  test_empire, red before green, next-day hunt as
  positive control; render tool tools/konight_render.gd.
  22 of 23 suites green, zero script errors (3,037
  PASS); eyes farm night report both orientations,
  waking line and Morning whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Baseline red unchanged, not this
  slice: test_expedition 4 FAIL (den preview, march
  chip); main front owns that slice and the pipe.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Hunt survives relaunch 2026-12-28 (watchdog):
  empire-runs-itself audit. Save restore rejoins a
  worker post through assign_worker, which zeroed
  hunt progress and the hungry half-work phase, so
  closing the app at dusk cost a nearly finished
  hunt its meat. Rejoining the same post now keeps
  both; a fresh post or job change still starts
  clean. Pins in test_homestead, red before green,
  job change as positive control; render tool
  tools/huntsave_render.gd. 22 of 23 suites green,
  zero script errors (3,039 PASS); eyes farm both
  orientations, meat line and buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Baseline red
  unchanged, not this slice: test_expedition 4 FAIL
  (den preview, march chip); main front owns that
  slice and the pipe. Next in item 8: patrol earn
  lock (Micheal lock pending, not built unasked),
  then item 9 endgame locks.

- Station queue keeps the pantry 2026-12-28
  (watchdog): empire-runs-itself audit. A Kiln or Gale
  queued rank times two every step with no cap, so one
  End Day batch spent the whole pantry into a multi-day
  oven or mill queue the player could not take back,
  and a scarce favorite arriving mid-day queued behind
  plain meals already spent. Workers refill covered
  stations as they drain now (rank times two waiting);
  throughput is the station's either way, 12 bakes and
  24 mills a day, and unspent ingredients stay the
  player's to redirect. Manual queueing stays uncapped,
  that is the player's own choice. Pins in
  test_homestead, red before green; render tool
  tools/queuepantry_render.gd. 22 of 23 suites green,
  zero script errors (3,041 PASS); eyes farm both
  orientations, Bread 12 header, Kiln at the oven.
  INDEX regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Baseline red unchanged,
  not this slice: test_expedition 4 FAIL (den preview,
  march chip); main front owns that slice and the pipe.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Favorites reserved for bonding kin 2026-12-28
  (watchdog): empire-runs-itself audit. Feeding walked
  the roster in order, so a plain eater ahead of a
  Shell spent the bread it would bond on while another
  meal stood, and bond stalled for roster-order luck.
  Bonding kin eat favorites in a first pass now, plain
  feeding after; full-bond plain-first and favorite-
  only feeding unchanged. Pin in test_homestead, red
  before green; render tool
  tools/favoritereserve_render.gd. 22 of 23 suites
  green, zero script errors (3,042 PASS); eyes farm
  both orientations, favorite line whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Baseline red unchanged,
  not this slice: test_expedition 4 FAIL (den preview,
  march chip); main front owns that slice and the pipe.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Claims land under the watch 2026-12-28
  (watchdog): empire-runs-itself audit. Guard coverage
  refreshed only at sleep, assign, recall, and load, so
  a node claimed (or won back from a raid) under a Fang
  already on Guard and Hunt work read Unguarded on the
  chip and preview all day, then guarded itself at
  night. Battle resolve now runs through GameState,
  which refreshes coverage at resolve; the battle scene
  calls that door. Pins in test_empire, red before
  green, rank one leaving the second claim open as
  control; render tool tools/claimguard_render.gd. 22
  of 23 suites green, zero script errors (3,046 PASS);
  eyes map both orientations, Guarded state whole
  (chip title ellipsizes, pre-existing). INDEX
  regenerated. LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Baseline red unchanged, not
  this slice: test_expedition 4 FAIL (den preview,
  march chip); main front owns that slice and the pipe.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Benched reads benched 2026-12-28 (watchdog):
  empire-runs-itself audit. Squad cap was one truth
  for battle, fight XP and the warband file, but the
  card word and roster summary still read assignment
  alone, so a sixth creature at cap four said
  marching while it neither marched, fought, nor
  earned XP. Card word now reads benched, squad full
  off marching_squad (hungry benched is plain hungry,
  not slower in a fight it misses), and the summary
  splits marching and benched. Pins in test_empire,
  red before green, first creature marching and the
  grown cap marching the fifth as controls; render
  tool tools/benchedcard_render.gd. 22 of 23 suites
  green, zero script errors (3,050 PASS); eyes card
  landscape, benched word whole, portrait sub line
  behind Settings/Map as in the secondjob baseline
  render, pre-existing. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Baseline red unchanged, not this
  slice: test_expedition 4 FAIL (den preview, march
  chip); main front owns that slice and the pipe.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Full day wraps to dawn 2026-12-28 (watchdog):
  empire-runs-itself audit. A saved farm clock at or
  past a full day clamped to exactly 720, and Sleep
  advances 720 minus the clock, so every night ran
  zero farm seconds forever while raids and hunger
  kept running; the junk-save pin called 720 inside
  the day. Load wraps a full day to dawn like
  Clock.advance, pin restated to that ruling (stale
  pin, not a regression: 720 elapsed is dawn, never
  a time inside the day). Pins in test_empire, red
  before green; render tool tools/clockwrap_render.gd.
  22 of 23 suites green, zero script errors (3,051
  PASS); eyes farm both orientations, Day 2 header
  and message whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Baseline red unchanged, not this
  slice: test_expedition 4 FAIL (den preview, march
  chip); main front owns that slice and the pipe.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Hungry report names the post's cost 2026-12-28
  (watchdog): empire-runs-itself audit. The card word
  paid hungry truth by post (marching slower, worker
  half work, benched plain), but the night report told
  every hungry creature "Slower until fed", workers
  and benched included. Report now reads the same
  state_word_for truth. Pin in test_empire, red before
  green; render tool tools/hungryreport_render.gd.
  22 of 23 suites green, zero script errors (3,052
  PASS); eyes farm night report both orientations,
  hungry lines and Morning whole, rest scrolls.
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Baseline red
  unchanged, not this slice: test_expedition 4 FAIL
  (den preview, march chip); main front owns that
  slice and the pipe. Next in item 8: patrol earn
  lock (Micheal lock pending, not built unasked),
  then item 9 endgame locks.

- Woke benched reads benched 2026-12-28
  (watchdog): empire-runs-itself audit. The card word
  and summary paid squad-cap truth, but the night
  report woke every squad creature "can march again",
  benched past the cap included. Woke line now reads
  the same state_word_for truth: worker returns to
  work, benched wakes benched, marching marches. Pin
  in test_empire, red before green, marching wake as
  control; render tool tools/wokereport_render.gd.
  22 of 23 suites green, zero script errors (2,998
  PASS recounted suite by suite; prior 3,052 paper
  did not recount). Eyes farm night report both
  orientations, portrait both woke lines whole,
  landscape benched line scrolls, Morning whole.
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Baseline red
  unchanged, not this slice: test_expedition 4 FAIL
  (den preview, march chip); main front owns that
  slice and the pipe. Next in item 8: patrol earn
  lock (Micheal lock pending, not built unasked),
  then item 9 endgame locks.

- Work button keeps an awake marcher 2026-12-28
  (watchdog): empire-runs-itself audit. Put creatures
  to work kept one marching by assignment count, so a
  knocked out squad creature counted as the one kept
  back and the only awake creature went to a chore,
  leaving nobody who could march or Fight until
  tomorrow. The keep-one count reads awake squad now,
  same truth as marching_squad and the card word.
  Pins in test_homestead, red before green, awake pair
  as control; render tool tools/kowork_render.gd.
  22 of 23 suites green, zero script errors (3,000
  PASS). Eyes farm both orientations, Nobody free to
  work and the Menu whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Baseline red unchanged, not this
  slice: test_expedition 4 FAIL (den preview, march
  chip); main front owns that slice and the pipe.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Hungry guard covers half its rank 2026-12-28
  (watchdog): empire-runs-itself audit. The card word
  and the hunt paid hungry half work, but the watch
  covered full rank on an empty stomach: a tier 2
  hungry Fang guarded both claims. Refresh guards now
  halves the rank rounded up, so rank one still stands
  over its one node. Pins in test_empire, red before
  green, fed tier two as control; render tool
  tools/hungryguard_render.gd. 22 of 23 suites green,
  zero script errors (3,057 PASS lines counted suite
  by suite). Eyes farm both orientations, hungry
  guard line and Menu whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Baseline red unchanged, not this
  slice: test_expedition 4 FAIL (den preview, march
  chip); main front owns that slice and the pipe.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Watch follows tonight's feeding 2026-12-28
  (watchdog): empire-runs-itself audit. Guard coverage
  refreshed before feed_day and never after, so a guard
  fed tonight still covered half rank on the map all next
  day, and a guard who went hungry still read guarded
  over both claims until the next night's raid roll
  narrowed it without warning. end_day now refreshes
  guards after feeding, before save. Pins in test_empire,
  red before green both directions, hungry watch before
  sleep as control; render tool
  tools/watchmorning_render.gd. 22 of 23 suites green,
  zero script errors (3,060 PASS). Eyes farm both
  orientations, fed watch dawn line and Menu whole.
  INDEX regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Baseline red unchanged,
  not this slice: test_expedition 4 FAIL (den preview,
  march chip); main front owns that slice and the pipe.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Warband file empty when nobody marches 2026-12-28
  (watchdog): empire-runs-itself audit. The map file
  re-derived marching on its own and, with every
  creature working or knocked out, dressed roster[0]
  as marching while Fight said nobody is marching.
  The file reads core marching_squad now, one truth
  for battle, XP, card word, and map; nobody marching
  is You alone. Pin in test_expedition, red before
  green, one awake squad creature as control; render
  tool tools/warbandempty_render.gd. 22 of 23 suites
  green, zero script errors (3,061 PASS). Eyes map
  both orientations, You alone at the Homestead,
  Fight dimmed, message whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Baseline red unchanged, not this
  slice: test_expedition 4 FAIL (den preview, march
  chip); main front owns that slice and the pipe.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Taken cache stays taken 2026-12-28 (watchdog):
  empire-runs-itself audit. A cache pays once, ever,
  in the march code, but caches_taken never entered
  the save, so Continue refilled every cache the road
  already paid and the same wood could be gathered
  every relaunch. The taken set saves and loads now,
  cleaned like explored; an old save without the
  field loads empty and playable. Pins in test_empire,
  red before green, gather before save as control;
  render tool tools/cachesave_render.gd. 22 of 23
  suites green, zero script errors (3,064 PASS);
  eyes map both orientations, Wood 2 and the taken
  line whole. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Baseline red unchanged, not this slice:
  test_expedition 4 FAIL (den preview, march chip);
  main front owns that slice and the pipe. Next in
  item 8: patrol earn lock (Micheal lock pending,
  not built unasked), then item 9 endgame locks.

- Capture joins as itself 2026-12-28 (watchdog):
  empire-runs-itself audit. The real capture flow hands
  resolve a battle unit, not the wild record, and the
  unit shape stripped species and rolled stats while
  keeping the netted HP, statuses, and captured flag:
  the new worker marched every later fight at the HP
  it was netted at, on flat base stats, species blank
  on its card, and a fusion child carried birth hp
  under its level-grown max the same way. Identity
  rides through the unit now (species, stats, level,
  look), resolve heals the record to identity shape
  with trait bonuses paid once, old battle-shaped
  saves heal on load with bond and post kept, fusion
  children carry no flat hp. Pins in test_empire, red
  before green through the real battle-unit flow;
  render tool tools/netidentity_render.gd. 22 of 23
  suites green, zero script errors (3,068 PASS); eyes
  roster card both orientations, Night Ferret stats
  whole (portrait Settings overlaps the card title,
  pre-existing). INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Baseline red unchanged, not this slice:
  test_expedition 4 FAIL (den preview, march chip);
  main front owns that slice and the pipe. Next in
  item 8: patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.

- Knocked out fighter earns its XP 2026-12-28
  (watchdog): empire-runs-itself audit. The battle marks
  its knocked out before resolve, and resolve paid XP
  to marching_squad read at that moment, so the KO'd
  fighter earned nothing and the first benched creature
  past the cap slid into the slice and earned for a
  fight it missed. The caller now names the fighters
  and XP pays them; headless callers keep the marching
  truth. Pin in test_empire, red before green by probe
  (KO xp 0, bench xp 30), awake fighter as control;
  render tool tools/koxp_render.gd. 22 of 23 suites
  green, zero script errors (3,069 PASS); eyes roster
  card both orientations, XP 30/100 on the knocked out
  card, words whole. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Baseline red unchanged, not this slice:
  test_expedition 4 FAIL (den preview, march chip);
  main front owns that slice and the pipe. Next in
  item 8: patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.

- Knocked out worker takes no fresh post 2026-12-28
  (watchdog): empire-runs-itself audit. The card toggle
  read Knocked out and core refused a KO squad creature
  a post, but a KO worker could still be reposted to
  its second job below the button, waking on a post it
  never took awake. The gate now refuses any job but
  the one it holds; same-post rejoin stays open for
  save restore, awake repost as control. Pins in
  test_empire, red before green; render tool
  tools/kopost_render.gd. 22 of 23 suites green, zero
  script errors (3,073 PASS); eyes roster card both
  orientations, Knocked out toggle whole (portrait
  Settings overlaps the card title, pre-existing).
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Baseline red
  unchanged, not this slice: test_expedition 4 FAIL
  (den preview, march chip); main front owns that
  slice and the pipe. Next in item 8: patrol earn
  lock (Micheal lock pending, not built unasked),
  then item 9 endgame locks.

- New empire inherits no old seal 2026-12-28
  (watchdog): empire-runs-itself audit. A takeover
  seal and a pending fight are session handoffs, and
  new_game cleared neither: claim a node, leave
  through Settings to Title instead of Return to Map,
  start New Game, and the fresh map sealed a takeover
  the new empire never won. new_game clears both now;
  load rides through it too. Pins in test_empire, red
  before green; render tool tools/freshstart_render.gd.
  22 of 23 suites green, zero script errors (3,075
  PASS lines counted suite by suite); eyes map both
  orientations, Day 1 Thorn Den objective whole, no
  seal. INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Baseline red
  unchanged, not this slice: test_expedition 4 FAIL
  (den preview, march chip); main front owns that
  slice and the pipe. Next in item 8: patrol earn
  lock (Micheal lock pending, not built unasked),
  then item 9 endgame locks.

- Den pins follow the den 2026-12-28 (watchdog):
  baseline red classified stale pin, not regression,
  ruling cited: Micheal moved the Thorn Den closer
  for the opening (2026-12-26, 13,100), and four
  test_expedition pins plus the march chip render
  tool kept probing its old hex (18,88), empty
  ground, so den preview, empty-den respawn words,
  and the chip destination read red while the game
  read right. Pins and render tool now read the
  den's hex off node_by_id, one truth in NODE_SPECS,
  so the next move cannot stale them. Red before
  green firsthand (147 PASS, 4 FAIL to 151/0).
  23 of 23 suites green, zero script errors (3,079
  PASS counted suite by suite); eyes chip both
  orientations, Thorn Den, 1 Briar, cost whole, ring
  on the den. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Baseline red is gone: no suite carries a standing
  FAIL. Next in item 8: patrol earn lock (Micheal
  lock pending, not built unasked), then item 9
  endgame locks.

- Third capture unlocks fusion 2026-12-28
  (watchdog): empire-runs-itself audit. Fusion locks
  with only two creatures, but the bond-and-fuse
  objective sent a two-creature empire to the Lab
  anyway, full bond or not, and the ring pointed
  nowhere: a refusal dressed as a plan. The objective
  now names the third capture that unlocks fusion
  (empty dens say End Day first) and rings the
  nearest live den, same truth as the capture
  objective. Pins in test_empire, red before green,
  third creature restoring the fuse objective as
  control; render tool tools/thirdcapture_render.gd.
  23 of 23 suites green, zero script errors (3,082
  PASS counted suite by suite); eyes farm both
  orientations, objective whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.

- Knocked out parent waits to wake 2026-12-28
  (watchdog): empire-runs-itself audit. A full-bond
  pair with one parent knocked out read "grow bond
  with favorite meals", though bond was already full
  and the Lab refuses a KO parent: the unlock step
  is waking, not feeding. The objective now names
  the knocked out parent, End Day, then fuse; an
  awake pair still reads Fuse them, and a third
  full-bond creature awake keeps the fuse objective
  (sleeping pair only when no awake pair exists).
  Pins in test_empire, red before green, woken
  parent as control; render tool
  tools/kofuse_render.gd. 23 of 23 suites green,
  zero script errors (3,084 PASS counted suite by
  suite); eyes farm both orientations, objective
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock pending,
  not built unasked), then item 9 endgame locks.

- Full bond cooks its meal first 2026-12-28
  (watchdog): empire-runs-itself audit. Fusion eats a
  favorite meal, but a full-bond pair with an empty
  pantry was told to fuse in the Lab, where preview
  refuses the missing meal: a refusal dressed as a
  plan, same class as the netless capture. The
  objective now names the meal to cook, read off the
  Lab's own meal rule (same tier either favorite, a
  graft the higher tier favorite); a meal in the
  pantry restores Fuse them. First wording ran a
  third line over the farm hint; shortened inside the
  panel's two-line reserve. Pin in test_empire, red
  before green, meal in pantry as control; render
  tool tools/fusemeal_render.gd. 23 of 23 suites
  green, zero script errors (3,085 PASS counted suite
  by suite); eyes farm both orientations, objective
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.

- Forbidden pair names its Core 2026-12-28
  (watchdog): empire-runs-itself audit. A full-bond
  Forbidden pair (kiln+fang and kin) with its meal
  cooked was told to fuse in the Lab, where preview
  refuses the missing Heirloom Core, and the first
  Core drops from the first stronghold boss this
  stage gates behind the fuse: a loop with no step
  named. The objective now names the Core and the
  stronghold whose boss pays it, and the ring stands
  on the nearest stronghold; a Core in the pantry or
  another payable full-bond pair restores Fuse them.
  Meal options now count only pairs the pantry can
  pay for, so a Forbidden pair's meal no longer
  covers another pair. Pins in test_empire, red
  before green, Core and payable pair as controls;
  render tool tools/forbidcore_render.gd. 23 of 23
  suites green, zero script errors (3,034 PASS
  counted suite by suite); eyes farm both
  orientations, objective whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.

- Nobody marching gate lives in core 2026-12-28
  (watchdog): empire-runs-itself audit. The Fight
  button and scene counted marching themselves, but
  can_fight never did, so a resolve arriving below
  the scene with every creature working paid XP,
  meat, captures, and claims for a fight nobody
  marched to. can_fight refuses nobody marching now
  and the scene reads that one gate, recall words
  kept. A real fight names its fighters, so an
  all-KO finish still pays: the gate stands at the
  start, not retroactively at the finish. Pins in
  test_expedition, red before green, one marching
  and named all-KO finish as controls; render tool
  tools/nomarch_render.gd. 23 of 23 suites green,
  zero script errors (3,092 PASS counted suite by
  suite); eyes map both orientations, Fight dimmed,
  recall message whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.

- Empty Thorn Den stops naming itself 2026-12-28
  (watchdog): empire-runs-itself audit. Day one won
  at the Thorn Den without a capture left it empty,
  but the objective still said march there and Fight,
  a Fight the empty den refuses, while the ring
  already stood on a live den: words and ring named
  different hunts. Day one names the Thorn Den only
  while it stands live; empty, the generic capture
  words agree with the ring. Pins in test_empire,
  red before green, live Thorn Den as control;
  render tool tools/emptythorn_render.gd. 23 of 23
  suites green, zero script errors (3,094 PASS
  counted suite by suite); eyes map both
  orientations, Bog Den card whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.

- Raided farmstead stops reading unclaimed
  2026-12-28 (watchdog): empire-runs-itself audit.
  The reclaim stage names a raided node win back, but
  the netless route and the empty-den step bypass that
  stage and read _node_claimed alone, so a farmstead
  claimed then raided before its first fiber paid was
  told "Claim the Old Farmstead": claim words over a
  node the player already owns. Both steps now read
  claimed-and-raided and say Win back, ring unchanged;
  unclaimed keeps Claim as control. Pins in
  test_empire, red before green; render tools
  tools/raidwords_render.gd and
  tools/raidwords_farm_render.gd. 23 of 23 suites
  green, zero script errors (3,042 PASS counted suite
  by suite); eyes farm and map both orientations,
  win-back objective whole in the panel, chip on the
  farmstead. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Named worker marches nobody 2026-12-28
  (watchdog): empire-runs-itself audit. The
  nobody-marching gate refused a worker-only resolve,
  but naming that worker as a fighter reopened it:
  the named-fighter exception took any roster id, so
  a post at home paid XP, meat, and a cleared den
  for a fight it never marched to, and earned fight
  XP beside a real marcher. Named fighters must hold
  squad assignment now; a squad creature knocked out
  in a real fight still pays. Pins in test_expedition,
  red before green, all-KO finish as control; render
  tool tools/namedworker_render.gd. 23 of 23 suites
  green, zero script errors (3,099 PASS counted suite
  by suite); eyes map both orientations, Fight dimmed,
  recall message whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.

- Named bench earns no fight XP 2026-12-28
  (watchdog): empire-runs-itself audit. The named
  worker gate refused a post at home, but naming
  the bench past the squad cap still paid it fight
  XP beside the marchers, awake or knocked out,
  though battle_roster never fielded it. An awake
  named fighter must be marching now and knocked
  out named fighters fill only the cap the
  marchers leave, so one fight pays squad_cap
  creatures at most; the all-KO finish still pays.
  Pins in test_expedition, red before green,
  marchers and all-KO finish as controls; render
  tool tools/namedbench_render.gd. 23 of 23 suites
  green, zero script errors (3,045 PASS counted
  suite by suite); eyes map both orientations,
  Fight dimmed, objective whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.

- Warlord capture refused in core 2026-12-28
  (watchdog): empire-runs-itself audit. Warlord
  creatures cannot be netted in battle, but that gate
  lived only in the battle scene: a resolve naming a
  warlord capture below it rostered the beast and paid
  capture XP. Core filters warlord captures now, so
  the hold still claims and pays its Core while the
  roster gains nobody; a plain wild capture at a den
  still joins. Pin in test_expedition, red before
  green, den capture as control; render tool
  tools/warlordnet_render.gd. 23 of 23 suites green,
  zero script errors (3,046 PASS counted suite by
  suite); eyes map both orientations, Cores 1,
  objective chip whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.

- Capture joins once 2026-12-28 (watchdog): empire-runs-
  itself audit. Warlord captures were refused in core,
  but any other named capture joined: naming one wild
  twice rostered twins and paid capture XP twice, and
  naming a creature already on the roster (or you)
  rostered a copy of your own. Only a wild foe nets now,
  a roster id joins no twin, and one wild named twice
  joins and pays once; the one real wild still joins.
  Pin in test_expedition, red before green; render tool
  tools/joinonce_render.gd. 23 of 23 suites green, zero
  script errors (3,102 PASS counted suite by suite);
  eyes map both orientations, Old Farmstead chip whole,
  two-creature warband plus You, Fight dimmed. INDEX
  regenerated. LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol earn
  lock (Micheal lock pending, not built unasked), then
  item 9 endgame locks.

- Kills pay only foes fielded 2026-12-28 (watchdog):
  empire-runs-itself audit. Captures joined once and
  warlords refused the net, but the dead count was
  taken on faith: naming nine dead at the one-foe
  Thorn Den paid nine meat and nine kills of XP, a
  netted foe paid meat beside its capture, and junk
  negative kills docked XP. Core clamps the dead to
  the foes the node fields minus the captures it
  accepted, so one foe has one fate. The old
  dead-wild pin named the den's only foe netted and
  dead at once; restated to the ruling, no floor
  lowered, real kills pinned paying. Pins in
  test_expedition, red before green, Bog Den capture
  as control; render tool tools/killcount_render.gd.
  23 of 23 suites green, zero script errors (3,105
  PASS counted suite by suite); eyes map both
  orientations, Bog Den chip whole, Fight dimmed.
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Next in item
  8: patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.

- Captures join only foes fielded 2026-12-28
  (watchdog): empire-runs-itself audit. Kills clamped
  to the field, but naming nine distinct wilds at the
  one-foe Thorn Den still rostered nine and paid nine
  captures of XP. Accepted captures cap at the foes
  the node fields now, one foe one fate; the first
  real wild still joins. Pin in test_expedition, red
  before green; render tool tools/netfield_render.gd.
  23 of 23 suites green, zero script errors (3,106
  PASS counted suite by suite); eyes map both
  orientations, two-creature warband plus You,
  objective chip whole, Fight dimmed. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.

- Captures are the foes fielded 2026-12-28
  (watchdog): empire-runs-itself audit. Capture
  count capped at the field, but identity was not:
  a Kiln wild named at the one-Briar Thorn Den
  joined and paid capture XP, handing any bloodline
  to day one. Each accepted capture spends one
  fielded slot of its bloodline now; strongholds
  and the Spire field warlords only, so no plain
  wild nets there. Two empire fixtures named the
  bypass (Gale at the Briar den, Gale at the
  Briar/Shell farmstead); restated to fielded
  captures, no floor lowered. Pins in
  test_expedition, red before green, fielded Briar
  as control; render tool tools/netkind_render.gd.
  23 of 23 suites green, zero script errors (3,108
  PASS counted suite by suite); eyes map both
  orientations, Bog Den chip whole, Fight dimmed,
  one creature plus You. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.

- Captures join wild-shaped 2026-12-28 (watchdog):
  empire-runs-itself audit. Capture bloodline matched
  the field, but the record named at resolve could
  arrive tier 4 with a second bloodline, foreign
  parts, level 10, a foreign species, and 999 stats,
  handing fusion's whole ladder to day one. The joined
  record is the foe the node fielded now: tier 1, one
  bloodline, its own parts, level 1, a species of its
  bloodline, stats banded to that species' roll, real
  trait kept, junk trait dropped. Identity inside the
  band crosses the net untouched; one empire fixture
  named stats no wild rolls (91/31/7/13/44) and was
  restated to band-edge rolled stats, no floor
  lowered. Pins in test_expedition, red before green,
  fielded wild as control; render tool
  tools/netshape_render.gd. 23 of 23 suites green,
  zero script errors (3,109 PASS counted suite by
  suite); eyes map both orientations, Old Farmstead
  chip whole, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.

- Node named is the node on the map 2026-12-28
  (watchdog): empire-runs-itself audit. Captures,
  kills, and fighters were read against core truth,
  but the node dict itself was taken on faith: a
  stronghold dict invented at the warband's feet
  paid its Heirloom Core at home, and a copy of the
  Thorn Den paid again because the real den never
  emptied. Core reads the canonical node by id now,
  in can_fight and resolve alike, so an invented or
  moved node refuses and a copy resolves against
  the real node once. Pins in test_expedition, red
  before green, the copy's first win paying as
  control; render tool tools/fakenode_render.gd.
  23 of 23 suites green, zero script errors (3,111
  PASS counted suite by suite); eyes map both
  orientations, Fight dimmed at home, Thorn Den
  chip whole. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.

- Battle roster fields the node on the map
  2026-12-28 (watchdog): empire-runs-itself audit.
  Can_fight and resolve read the canonical node,
  but battle_roster still took the dict named: a
  Thorn Den dict wearing stronghold kind and Kiln
  bloodlines fielded warlords below the scene,
  and an invented den fielded foes that exist
  nowhere. Roster reads canonical by id now, an
  unknown node fields nobody; the real den's one
  Briar is the control. Claimed-stronghold pin
  added beside it: first win pays, second resolve
  refuses already claimed, no XP or meat twice.
  Pins in test_expedition, red before green;
  render tool tools/rostertruth_render.gd. 23 of
  23 suites green, zero script errors (3,058 PASS
  counted suite by suite); eyes map both
  orientations, Thorn Den chip whole, Fight lit.
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock pending,
  not built unasked), then item 9 endgame locks.
  Parked note: a raided stronghold (unreachable,
  raids hit resource nodes only) would not clear
  its raided flag on a win; fix with any raid
  expansion, not before.

- Guard derived, never set by hand 2026-12-28
  (watchdog): empire-runs-itself audit. Coverage
  reads "derived never stored by hand", but
  set_guard still stored guarded on any node dict
  named, raid-proof with no Fang posted until the
  next refresh overwrote it; no live caller, only
  two test fixtures. Door deleted, fixtures restated
  through apply_guard_coverage, pin red before green
  (170 PASS, 1 FAIL to 171/0). Render tool
  tools/guardderived_render.gd. 23 of 23 suites
  green, zero script errors (3,114 PASS counted
  suite by suite); eyes map both orientations,
  Guarded chip whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.

- Capture joins unmarked and awake 2026-12-28
  (watchdog): empire-runs-itself audit. Captures
  joined wild-shaped in tier, parts, and stats, but
  the record named at resolve could still wear
  fusion's signature and immunity, arrive knocked
  out 99 days, and hungry: earned marks and a down
  state no netted foe carries. Joined record clears
  all four now. Pin in test_expedition, red before
  green (171 PASS, 1 FAIL to 172/0); render tool
  tools/unmarked_render.gd. 23 of 23 suites green,
  zero script errors (3,060 PASS counted suite by
  suite); eyes map both orientations, objective chip
  whole, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Nameless capture joins nobody 2026-12-28
  (watchdog): empire-runs-itself audit. Join-once
  read ids, but an empty id skipped the read, so the
  same nameless Mire named twice at the Bog Den (two
  Mire fielded) joined twice and paid two captures of
  XP, both rostered with no identity for save, editor,
  or fighter naming to tell apart. Every foe fielded
  carries an id; a record with none was never fielded
  and joins nobody, the real foe beside it still joins.
  Pin in test_expedition, red before green (172 PASS,
  1 FAIL to 173/0); render tool
  tools/nameless_render.gd. 23 of 23 suites green,
  zero script errors (3,061 PASS counted suite by
  suite); eyes map both orientations, objective chip
  whole, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Capture joins own-faced 2026-12-28 (watchdog):
  empire-runs-itself audit. Captures joined
  wild-shaped, unmarked, and awake, but the look
  genome crossed the net: posture, skin, and ear
  grafts from another species, pattern and iris in
  a second bloodline, forbidden vein and ancestry,
  all read by the body builder whether or not a
  second bloodline stands beside it. A wild foe
  carries no genome; joined record erases it and
  wears its own species throughout. Pin in
  test_expedition, red before green (173 PASS, 1
  FAIL to 174/0); render tool
  tools/ownfaced_render.gd. 23 of 23 suites green,
  zero script errors (3,117 PASS counted suite by
  suite); eyes map both orientations, objective
  chip whole, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Capture joins own-named 2026-12-28 (watchdog):
  empire-runs-itself audit. Captures joined
  wild-shaped, unmarked, awake, and own-faced, but
  the name beside a valid species was taken on
  faith: a Briar could join wearing a warlord's
  name on its card, in reports, and in the save.
  A wild foe is named for its species; the joined
  record is too. Pin in test_expedition, red before
  green (174 PASS, 1 FAIL to 175/0); render tool
  tools/ownnamed_render.gd. 23 of 23 suites green,
  zero script errors (3,063 PASS counted suite by
  suite); eyes map both orientations, Old Farmstead
  chip whole, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Capture joins with no meal credit 2026-12-28
  (watchdog): empire-runs-itself audit. Captures
  joined wild-shaped, unmarked, awake, own-faced,
  and own-named, but meal_rest crossed the net:
  it is earned by eating (Tireless rests fed the
  dawn after a meal), so a Tireless capture named
  with the credit rested fed its first dawn
  without ever eating. The trait is the foe's own
  and crosses; the credit clears. Pin in
  test_expedition, red before green (175 PASS, 1
  FAIL to 176/0), trait as control; render tool
  tools/mealcredit_render.gd. 23 of 23 suites
  green, zero script errors (3,119 PASS counted
  suite by suite); eyes map both orientations,
  Old Farmstead chip whole, Fight dimmed. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Capture joins with its own default program
  2026-12-28 (watchdog): empire-runs-itself audit.
  Captures joined wild-shaped, unmarked, awake,
  own-faced, own-named, and unfed, but a written
  gambit program crossed the net: six lines named
  at resolve sat locked only until tier and bond
  grew, then woke as a program nobody earned or
  wrote. The joined record carries the foe's tier 1
  defaults now, one source in Battle (default
  program made static, expedition reads it). Pin in
  test_expedition, red before green (176 PASS, 1
  FAIL to 177/0); render tool
  tools/ownprogram_render.gd. 23 of 23 suites
  green, zero script errors (3,120 PASS counted
  suite by suite); eyes map both orientations, Old
  Farmstead chip whole, Fight dimmed. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Capture joins under no borrowed identity
  2026-12-29 (watchdog): empire-runs-itself audit.
  Captures joined wild-shaped, unmarked, awake,
  own-faced, own-named, unfed, and with their own
  default program, but join-once read roster ids
  only: You and the warlords are fielded fresh
  every fight and never sit in the roster, so a
  capture wearing your id (or a warlord's) joined
  and the next battle fielded two units under one
  id, orders and fighter naming reaching only the
  first. Those ids are never a wild foe's own and
  join nobody now; the real foe beside it still
  joins. Pin in test_expedition, red before green
  (177 PASS, 1 FAIL to 178/0); render tool
  tools/borrowedid_render.gd. 23 of 23 suites green,
  zero script errors (3,121 PASS counted suite by
  suite); eyes map both orientations, Old Farmstead
  chip whole, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Capture joins under no future identity
  2026-12-29 (watchdog): empire-runs-itself audit.
  Captures joined under no borrowed identity, but
  wild ids carry the serial battle_roster minted
  them with: a capture wearing the next serial a
  den will field joined today, and a later battle
  fielded two units under one id, the capture
  marching beside its namesake foe. A serial past
  the counter was never fielded and joins nobody
  now; the real foe beside it still joins. Pin in
  test_expedition, red before green (178 PASS, 1
  FAIL to 179/0); render tool
  tools/futureid_render.gd. 23 of 23 suites green,
  zero script errors (3,122 PASS counted suite by
  suite); eyes map both orientations, Old Farmstead
  chip whole, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Guard rank is earned, not named 2026-12-29
  (watchdog): empire-runs-itself audit. Coverage was
  derived from Fang posts, but the rank named in a
  guard dict was taken on faith: rank 99 covered all
  six claimed resource nodes, raid-proof with one
  Fang. Rank is job rank, tier caps at 4 and an Apex
  works at tier + 1, so core clamps one guard's watch
  to five; a second guard still covers the sixth.
  Pins in test_expedition, red before green (180 PASS,
  1 FAIL to 181/0), apex-plus-second as control;
  render tool tools/guardrank_render.gd. 23 of 23
  suites green, zero script errors (3,069 PASS counted
  suite by suite); eyes map both orientations,
  objective chip whole, Fight dimmed. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Job rank is earned, not named 2026-12-29
  (watchdog): empire-runs-itself audit. Guard rank
  was capped at five, but job_rank read the tier
  named: a tier 99 record worked at rank 99,
  queueing rank-times-two mill and cook recipes
  and hunting rank meat a day. Tier caps at 4 in
  fusion, so core clamps the named tier to the cap
  (Apex 5, second job 3); no tier holds no post.
  Pins in test_homestead, red before green (176
  PASS, 2 FAIL to 178/0); render tool
  tools/jobrank_render.gd. 23 of 23 suites green,
  zero script errors (3,071 PASS counted suite by
  suite); eyes farm both orientations, objective
  and buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Spire gate needs both named strongholds
  2026-12-29 (watchdog): empire-runs-itself audit.
  spire_unlocked scanned for an unclaimed stronghold
  and found none when one was missing from the map,
  so absence opened the Spire with only one hold
  claimed. Both named holds must stand claimed now;
  a duplicate of one is not the other. Pin in
  test_expedition, red before green (181 PASS,
  1 FAIL to 182/0), both-claimed as control; render
  tool tools/spireseal_render.gd. 23 of 23 suites
  green, zero script errors (3,072 PASS counted
  suite by suite); eyes map both orientations,
  objective chip whole, Fight dimmed. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Squad cap counts named strongholds only
  2026-12-29 (watchdog): empire-runs-itself audit.
  The Spire gate read both named holds, but squad
  cap scanned the node list for claimed strongholds:
  a duplicate of the one claimed hold plus an
  invented claimed stronghold (mangled save) widened
  the squad to six on one conquest, and the same
  scan fed the first-Core count. One named-holds
  count owns cap, preview prize, and Core now; the
  second named hold still widens to six. Pin in
  test_expedition, red before green (182 PASS,
  1 FAIL to 183/0); render tool
  tools/capnamed_render.gd. 23 of 23 suites green,
  zero script errors (3,128 PASS counted suite by
  suite); eyes map both orientations, objective chip
  whole, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Daily pay reads named nodes once 2026-12-29
  (watchdog): empire-runs-itself audit. Squad cap
  read named holds, but end_day and the guard watch
  scanned the node list as listed: a duplicate
  claimed farmstead and an invented claimed node
  (mangled save) each paid every day and ate guard
  slots, and a yield named 99 in the record paid 99.
  One named-nodes read in spec order owns pay, raid
  roll, respawn, and watch now; pay is spec yield,
  and preview words read the same spec, so words
  never promise what the day does not pay. Pin in
  test_expedition, red before green (183 PASS, 1
  FAIL to 184/0), second named node as control;
  render tool tools/namedpay_render.gd. 23 of 23
  suites green, zero script errors (3,129 PASS
  counted suite by suite); eyes map both
  orientations, objective chip whole, Fight dimmed.
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Next in item
  8: patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Defenders read spec, not the record 2026-12-29
  (watchdog): empire-runs-itself audit. Daily pay read
  spec yield, but the fight, preview words, defender
  presence and body, and the capture/kill cap still
  read the bloodlines named in the node record: a
  Thorn Den record naming nine Kiln (mangled save)
  fielded nine Kiln on day one and paid nine kills,
  and an emptied record fielded nobody. One spec
  read owns all five now; emptied record still fields
  its one Briar as control. Pin in test_expedition,
  red before green (184 PASS, 1 FAIL to 185/0);
  render tool tools/specfoes_render.gd. 23 of 23
  suites green, zero script errors (3,130 PASS counted
  suite by suite); eyes map both orientations, Thorn
  Den chip whole, Fight live. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Node identity reads spec 2026-12-29 (watchdog):
  empire-runs-itself audit. Defenders and daily pay
  read spec, but kind, place, and name still came off
  the record: a Thorn Den record wearing stronghold
  kind at the homestead hex under the Spire's name
  (mangled save) hid the den from its own hex and
  fought as a stronghold at home. Core reads by id
  restamp identity from spec (claimed, raided, and
  respawn stay the record's earned state), places
  are the named specs at their spec hexes, and load
  plus scene rebuild heal the raw list before draw.
  Pin in test_expedition, red before green (185 PASS,
  1 FAIL to 186/0), homestead at its hex as control;
  render tool tools/specplace_render.gd. 23 of 23
  suites green, zero script errors (3,076 PASS
  counted suite by suite); eyes map both
  orientations, Thorn Den chip whole, Fight live,
  Homestead its own label. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Raided stands only where raids land 2026-12-29
  (watchdog): empire-runs-itself audit. Node identity
  read spec, but raided was taken as earned state
  anywhere: a claimed stronghold record wearing it
  (mangled save) reopened in can_fight, and resolve
  never cleared the flag there, so the hold paid win
  XP and meat forever; an unclaimed node wearing it
  previewed as taken back before it was ever yours.
  Raids land only on claimed farmstead/sawmill/mine
  nodes, and the identity heal clears it everywhere
  else; the claimed, raided farmstead still wins
  back as control. Pin in test_expedition, red before
  green (186 PASS, 1 FAIL to 187/0); render tool
  tools/raidhold_render.gd. 23 of 23 suites green,
  zero script errors (3,132 PASS counted line by
  line); eyes map both orientations, Swarm
  Stronghold label whole, Fight dimmed, no raided
  banner. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Chip pay reads spec 2026-12-29 (watchdog):
  empire-runs-itself audit. Core pay and preview read
  spec yield, but the identity heal restamped only
  kind, place, and name, and the march chip and
  takeover panel read the record's own yield: a
  farmstead record naming 99 fiber (mangled save)
  promised 99 a day on the chip while the day paid
  2, and its bloodlines still named Kiln to raw-list
  readers. The heal restamps yield and bloodlines
  from spec with identity. Pin in test_expedition,
  red before green (187 PASS, 1 FAIL to 188/0),
  sawmill chip naming its real 3 Wood as control;
  render tool tools/chipyield_render.gd. 23 of 23
  suites green, zero script errors (3,133 PASS counted
  suite by suite); eyes map both orientations, Old
  Farmstead label whole, Fight live. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Respawn stands only on dens, two days at most
  2026-12-29 (watchdog): empire-runs-itself audit.
  Identity, pay, defenders, and raided healed from
  spec, but respawn was taken as named: a Thorn Den
  record naming 99 respawn days (mangled save)
  locked the first capture den for a season, and a
  farmstead wearing respawn reported itself
  respawned at dawn. Resolve sets a won den to two
  days, so the identity heal clamps dens to that
  and clears respawn everywhere else; a den at one
  day still reads tomorrow as control. Pin in
  test_expedition, red before green (188 PASS, 1
  FAIL to 189/0); render tool
  tools/respawnbound_render.gd. 23 of 23 suites
  green, zero script errors (3,134 PASS counted
  suite by suite); eyes map both orientations,
  empty den back in 2 days, Fight dimmed. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Claimed stands only where claiming lands
  2026-12-29 (watchdog): empire-runs-itself audit.
  Identity, pay, defenders, raided, and respawn
  healed from spec, but claimed was taken as named:
  a Thorn Den or Spire record wearing it (mangled
  save) showed its structure and name through fog,
  claimed means known, though resolve never claims
  either, and a homestead record without it could
  hide home the same way. The identity heal clears
  claimed on dens and the Spire and restamps home;
  an earned farmstead claim still stands as
  control. Pin in test_expedition, red before green
  (189 PASS, 1 FAIL to 190/0); render tool
  tools/claimbound_render.gd. 23 of 23 suites
  green, zero script errors (3,135 PASS counted
  suite by suite); eyes map both orientations,
  Thorn Den chip whole, Fight live. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- A day's march is earned, not named 2026-12-29
  (watchdog): empire-runs-itself audit. Node state
  healed to earned bounds, but move_left was taken
  as named: load clamped it to 99 and core spent
  whatever stood there, so a mangled save marched
  three days of road in one day. Core clamps the
  purse to MOVE_PER_DAY before spending and load
  clamps to the same grant, so the title never
  promises a march the day cannot pay; a full
  honest day still marches its whole road as
  control. Pins in test_expedition, red before
  green (190 PASS, 2 FAIL to 192/0), stale 99 pin
  in test_empire re-ruled to 30 same slice; render
  tool tools/marchpurse_render.gd. 23 of 23 suites
  green, zero script errors (3,137 PASS counted
  suite by suite); eyes map both orientations,
  Day 1 Move 30, Thorn Den chip whole, Fight
  dimmed. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Warband stands on the map 2026-12-29 (watchdog):
  empire-runs-itself audit. Move purse clamped to
  the day's grant, but warband_pos was taken as
  named: a record naming a position off the 200x200
  country (mangled save) refused every march "off
  the map" forever, camera over void. Load keeps
  the fresh homestead ground for an off-map record
  and core heals home before pathing; an honest
  position still marches from where it stands as
  control. Pins in test_expedition, red before green
  (193 PASS, 1 FAIL to 194/0); render tool
  tools/offmaphome_render.gd. 23 of 23 suites green,
  zero script errors (3,139 PASS counted suite by
  suite); eyes map both orientations, Day 1 Move 25,
  Thorn Den chip whole, Fight live. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Explored stands only on the map 2026-12-29
  (watchdog): empire-runs-itself audit. Warband
  position healed home, but explored keys were taken
  as named: fog paint read each key as a tile index,
  so a record naming 9999,-50 or a bare word
  (mangled save) painted a wrong tile or crashed
  the cache-beacon pass on parts[1]. Load keeps
  canonical in-bounds cells only, and fog paint and
  the beacon pass skip off-map keys however they
  arrived; an honest explored cell still stands as
  control. Pin in test_empire, red before green
  (258 PASS, 1 FAIL to 259/0); render tool
  tools/exploredbound_render.gd. 23 of 23 suites
  green, zero script errors (3,084 PASS counted
  suite by suite); eyes map both orientations,
  Day 1 Move 30, Thorn Den chip whole, Fight
  dimmed, fog honest. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Places are the named specs 2026-12-29 (watchdog):
  empire-runs-itself audit. Node identity healed by
  id, but the raw list kept whatever arrived: an
  invented place, an id-less record, or a second copy
  of a real place (mangled save) stayed in the list
  map paint and objective words walk, reading
  pos/kind/claimed straight off the record. The heal
  drops non-spec and duplicate records before
  restamping, first copy stands; an earned farmstead
  claim still stands as control. Pin in
  test_expedition, red before green (194 PASS, 1 FAIL
  to 195/0); render tool tools/namedplaces_render.gd.
  23 of 23 suites green, zero script errors (3,140
  PASS counted suite by suite); eyes map both
  orientations, Day 1 Move 30, Thorn Den chip whole,
  Fight dimmed, no invented place. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Stations are the named mill and oven 2026-12-29
  (watchdog): empire-runs-itself audit. Places were
  the named specs, but stations loaded as named: an
  invented station, junk or mill work in the oven
  queue, a missing mill, or progress past the bake
  (mangled save) crashed kitchen rows and the station
  step, or baked for free. One heal in core owns the
  named mill and oven, each queue its own recipes in
  order, progress only inside the head recipe's time;
  load, queue, rows, and advance all read through it.
  Pins in test_homestead, red before green (179 PASS,
  1 FAIL to 180/0), honest bread finishing as control;
  render tool tools/namedstations_render.gd. 23 of 23
  suites green, zero script errors (3,087 PASS counted
  suite by suite); eyes farm both orientations,
  objective and buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Plots are the sixteen named plots 2026-12-29
  (watchdog): empire-runs-itself audit. Stations were
  the named mill and oven, but plots loaded as named:
  an invented growing crop crashed the plot step on
  CROPS[crop], a locked plot could stand ready to
  harvest, junk growth/watered crashed reads, and the
  count itself was whatever arrived (mangled save).
  One heal in core owns the sixteen plots, honest
  state/crop/growth in range, locked stands bare;
  load, advance, and the farm field all read through
  it. Pins in test_homestead, red before green (181
  PASS, 1 FAIL plus script error to 182/0), honest
  wheat ripening as control; render tool
  tools/namedplots_render.gd. 23 of 23 suites green,
  zero script errors (3,089 PASS counted suite by
  suite); eyes farm both orientations, objective and
  buttons whole. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Hens are the four named hens 2026-12-29
  (watchdog): empire-runs-itself audit. Plots were
  the sixteen named plots, but hens loaded as named:
  a timer past laying, missing keys, junk or negative
  eggs, or a fifth hen (mangled save) laid hundreds
  of free eggs in one step, crashed collect on the
  missing key, or subtracted from the pantry. One
  heal in core owns the four hens, honest timer
  inside one laying cycle, honest eggs in the
  pantry's range; load, advance, and collect all
  read through it. Pins in test_homestead, red
  before green (183 PASS, 1 FAIL plus script error
  to 184/0), honest hen laying as control; render
  tool tools/namedhens_render.gd. 23 of 23 suites
  green, zero script errors (3,091 PASS counted
  suite by suite); eyes farm both orientations,
  four hens at the coop, objective and buttons
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock pending,
  not built unasked), then item 9 endgame locks.
- Codex rows are real retired parents 2026-12-29
  (watchdog): empire-runs-itself audit. Hens were
  the four named hens, but codex loaded as named:
  a junk row alone (mangled save) unlocked gambits
  and workers before any capture, an invented
  bloodline stood as a parent, and a duplicate
  parent stood twice. Load keeps named creatures
  of a real bloodline, first copy stands; an honest
  parent still stands and keeps the earn as control.
  Pins in test_empire, red before green (259 PASS,
  2 FAIL to 261/0); render tool
  tools/namedcodex_render.gd. 23 of 23 suites green,
  zero script errors (3,148 PASS counted suite by
  suite); eyes farm both orientations, objective
  and buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Pantry holds the named items 2026-12-29
  (watchdog): empire-runs-itself audit. Codex rows
  were real retired parents, but the pantry loaded
  as named: load replaced the fresh pantry wholesale,
  so a partial record (mangled save) left named items
  missing where battle, map, and craft read keys
  directly, a script error not an empty shelf, and an
  invented item stood in the pantry. The fresh keys
  are the named set; missing or junk-typed counts
  stand at zero, never refilled to the starter grant,
  honest counts stand. Pins in test_empire, red
  before green (260 PASS, 2 FAIL to 262/0), stale
  junk-inventory pin re-ruled same slice (wood stands
  present at zero); render tool
  tools/namedpantry_render.gd. 23 of 23 suites green,
  zero script errors (3,149 PASS counted suite by
  suite); eyes map both orientations, Wood 5, Fiber
  0, Nets 0 whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Taken caches stand only on real cache cells
  2026-12-29 (watchdog): empire-runs-itself audit.
  Pantry held the named items, but taken-cache keys
  loaded as named: junk words, off-map cells, and
  ground holding no cache (mangled save) stood in
  the set and could crowd the cap ahead of an honest
  taken cache, refilling it on Continue. Load keeps
  canonical in-bounds cells cache_at pays on only;
  the honest road cache still stands as control.
  Pin in test_empire, red before green (262 PASS, 1
  FAIL to 263/0); render tool
  tools/takencells_render.gd. 23 of 23 suites green,
  zero script errors (3,150 PASS counted suite by
  suite); eyes map both orientations, Day 1 Move 30,
  Fight dimmed. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Roster rows are real creatures 2026-12-29
  (watchdog): empire-runs-itself audit. Taken caches
  stood only on real cache cells, but roster dicts
  loaded as named: two junk rows (mangled save)
  unlocked gambits and workers before any capture
  and stood as creatures with no bloodline. Load
  keeps named creatures of a real bloodline only;
  a roster with none real keeps the fresh starter,
  honest starter stands as control. Pins in
  test_empire, red before green (263 PASS, 2 FAIL
  to 265/0); render tool tools/namedroster_render.gd.
  23 of 23 suites green, zero script errors (3,152
  PASS counted suite by suite); eyes map both
  orientations, Day 1 Move 30, Fight dimmed. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Creature fields stand at earned bounds 2026-12-29
  (watchdog): empire-runs-itself audit. Roster rows
  were real creatures, but their fields loaded as
  named: a mangled record stood tier 99 with bond
  99, level 99, a second bloodline at tier 1, a job
  it cannot hold, and stats no fusion or level can
  reach. Load heals to the caps the game pays: tier
  4, full bond 3, level 10 with xp inside its
  threshold, second only from fusion, work only at
  a held job, named stats inside four times base
  (speed near base, it never scales); an honest
  tier 2 hybrid at its second job stands as
  control. Pin in test_empire, red before green
  (265 PASS, 1 FAIL to 266/0); render tool
  tools/earnedbounds_render.gd. 23 of 23 suites
  green, zero script errors (3,098 PASS counted
  suite by suite); eyes map both orientations,
  Day 1 Move 30, objective chip whole, Fight
  dimmed. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Parts are real parts in their own slots
  2026-12-29 (watchdog): empire-runs-itself audit.
  Creature fields stood at earned bounds, but parts
  loaded as named: a mangled record wore an invented
  head, a head part on its limbs, a number for hide,
  and no tail, and another record's parts were a
  bare word (mangled save). Battle reads parts as a
  slot map and fusion indexes all four slots, so
  junk parts crash both. Load keeps a named part
  only when it is real and belongs in that slot,
  else the dominant bloodline's own part stands;
  deep lineage carries a grandparent's part, so an
  honest tier 3 hybrid wearing gale wings stands as
  control. Pin in test_empire, red before green
  (266 PASS, 1 FAIL to 267/0); render tool
  tools/namedparts_render.gd. 23 of 23 suites
  green, zero script errors (3,099 PASS counted
  suite by suite); eyes map both orientations,
  Day 1 Move 30, objective chip whole, Fight
  dimmed. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Identity is real identity 2026-12-29
  (watchdog): empire-runs-itself audit. Parts stood
  in their slots, but species, trait, signature,
  immunity, lineage, and the look genome loaded as
  named: a tier 1 record (mangled save) stood as an
  invented species with an invented trait, a
  signature and immunity no fusion paid, three
  parents, and a bare word for its look, which the
  body builder reads as a map. Species heals to a
  real species of its bloodlines (by name when an
  old record carries no species field), trait to a
  real trait or none, signature and immunity restate
  from the bloodlines, lineage keeps at most the two
  parents fusion pays and only past tier 1, and the
  look genome heals field by field; tier 1 wears no
  genome. An honest hybrid keeps its species, trait,
  parents, and look as control. Pin in test_empire,
  red before green (267 PASS, 1 FAIL to 268/0);
  render tool tools/namedidentity_render.gd. 23 of
  23 suites green, zero script errors (3,155 PASS
  counted suite by suite); eyes map both
  orientations, Day 1 Move 30, objective chip whole,
  Fight dimmed. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Gambit lines are real lines 2026-12-29
  (watchdog): empire-runs-itself audit. Identity
  stood real, but gambits loaded as named: a bare
  word for the program, junk rows among the lines, a
  line missing its if/do (the editor indexes both
  directly), junk clause and on fields, and more
  lines than the editor can ever write (mangled
  save) crashed battle and the editor. Load keeps at
  most the six written lines, dict rows only, text
  if/do with the plain fallback, a text clause, a
  bool on; unknown words stand, the editor warns on
  them in the core's own words. An honest compound
  line switched off stands as control. Pin in
  test_empire, red before green (268 PASS, 1 FAIL to
  269/0); render tool tools/namedgambits_render.gd.
  23 of 23 suites green, zero script errors (3,156
  PASS counted suite by suite); eyes map both
  orientations, Day 1 Move 30, objective chip whole,
  Fight dimmed. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Knockout is a day, hunger is a fact 2026-12-29
  (watchdog): empire-runs-itself audit. Gambit lines
  stood real, but ko_days and hungry loaded as named:
  a record naming 99 (mangled save) benched a creature
  for a season against the knockout-a-day law, a dict
  ko_days crashed every int() read of it, and junk
  hungry read as starving. Load clamps ko_days to the
  one day battle pays, junk types stand at zero, and
  hungry stands only as a real bool; an honest
  knocked-out hungry creature stands as control. Pin
  in test_empire, red before green (269 PASS, 1 FAIL
  to 270/0); render tool tools/koday_render.gd. 23 of
  23 suites green, zero script errors (3,102 PASS
  counted suite by suite); eyes map both orientations,
  Day 1 Move 30, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Day state is real day state (2026-12-29, main front
  finishing a timed-out watchdog slice): meal_rest,
  work_toggle, and hunt_timer loaded as named, so junk
  meal_rest rested a Tireless creature unfed, junk
  work_toggle flipped the hungry half-work phase, and
  a hunt_timer past a day paid free meat on the first
  step (a dict timer crashed float()). Meal rest
  stands only as a real bool on a Tireless creature,
  work_toggle only as a real bool, hunt timer only
  inside the day it counts, outside stands at zero;
  an honest resting Tireless hunter mid-day stands as
  control. Pin in test_empire (271/0 after heal; red
  state from the timed-out run unconfirmed, pin
  written red-first); render tool
  tools/daystate_render.gd. 23 of 23 suites green,
  zero script errors (3,158 PASS counted suite by
  suite); eyes map both orientations, Day 1 Move 30,
  Fight dimmed. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9 endgame
  locks.
- Earned state is real earned state 2026-12-29
  (watchdog): empire-runs-itself audit. Day state
  stood honest, but node claimed/raided/respawn
  types loaded as named: a farmstead wearing
  claimed "yes" (mangled save) crashed bool() in
  the heal itself, a dict respawn_days crashed
  int() the same way, aborting Continue mid-load,
  and junk raided stood as taken back. Claimed
  and raided stand only as real bools, junk
  respawn stands at zero, a junk-typed node id
  is no place; an honest claimed and raided mine
  stands as control. Pin in test_expedition, red
  before green (script errors in heal to 196/0);
  render tool tools/earnedstate_render.gd. 23 of
  23 suites green, zero script errors (3,159 PASS
  counted suite by suite); eyes map both
  orientations, Day 1 Move 30, objective chip
  whole, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- One day across the empire 2026-12-29 (watchdog):
  empire-runs-itself audit. Earned state stood real,
  but the day itself was two records: Wait an hour at
  dusk crossed dawn on the farm alone, so farm day ran
  ahead of map day forever and crops, hens, and
  workers ran a day nobody ate through, and a record
  naming the days apart kept both. Waiting settles at
  evening and says so, Sleep owns the night, and load
  keeps the later day as the empire's one day; a
  morning wait still passes its hour as control. Pins
  in test_homestead and test_empire, red before green
  (script error abort on the missing wait, then
  186/0 and 272/0); render tool
  tools/oneday_render.gd. 23 of 23 suites green, zero
  script errors (3,162 PASS counted suite by suite);
  eyes farm both orientations, Day 7, evening words
  whole, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Every named place stands 2026-12-29 (watchdog):
  empire-runs-itself audit. Places were the named
  specs, but a partial list (mangled save) kept only
  what arrived, so a missing stronghold or Spire was
  gone for good and progression ended at a place that
  no longer existed. The heal stands each missing
  named place again fresh, home claimed as always;
  an earned claim already in the list stands as
  control. Pin in test_expedition, red before green
  (196 PASS, 1 FAIL to 197/0); render tool
  tools/allplaces_render.gd. 23 of 23 suites green,
  zero script errors (3,163 PASS counted suite by
  suite); eyes map both orientations, Day 1 Move 30,
  Thorn Den chip whole, Fight dimmed, Homestead
  stands again. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Battle shape cannot unheal 2026-12-29
  (watchdog): empire-runs-itself audit. Every
  named place stood, but an old battle-shaped
  record healed after every field heal, rebuilding
  stats from flat battle fields with raw int()
  reads, so a dict max_hp crashed Continue and a
  named power of 99999 stood past every cap the
  field heal had just paid, with an xp pile back
  on a level 10. The rebuild pays the same bounds:
  junk types stand at base, real numbers clamp to
  four times base (speed near base), xp inside its
  threshold; an honest old record stands as
  control. Pin in test_empire, red before green
  (272 PASS, 1 FAIL plus script error to 273/0);
  render tool tools/battleshape_render.gd. 23 of
  23 suites green, zero script errors (3,164 PASS
  counted suite by suite); eyes map both
  orientations, Day 1 Move 30, objective chip
  whole, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Battle state does not ride the roster 2026-12-29
  (watchdog): empire-runs-itself audit. Battle shape
  healed only when hp, captured, statuses, or max_hp
  named it, so a plain roster record carrying ct,
  warlord, player_avatar, keep, dead, and shield
  loaded as named (mangled save): the next fight read
  ct raw (a dict crashes float(), a pile starts
  ready), fielded a roster creature as a warlord
  wearing your net hand, and team/wild said foe.
  Battle keys leave every roster record at load,
  after the battle-shape rebuild reads the flat
  fields it heals from, one BATTLE_KEYS list shared
  with heal_record; team and wild restate as yours.
  An honest record stands as control. Pin in
  test_empire, red before green (273 PASS, 1 FAIL to
  274/0); render tool tools/battleride_render.gd.
  23 of 23 suites green, zero script errors (3,165
  PASS counted suite by suite); eyes map both
  orientations, Day 1 Move 30, objective chip whole,
  Fight dimmed. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Every battle-minted key leaves the roster
  2026-12-29 (watchdog): empire-runs-itself audit.
  Battle state no longer rode the roster, but the
  one BATTLE_KEYS list both heals read was missing
  moved_by_hand and walk_steps, the two keys a
  fight mints on a marching unit, so a captured
  creature that had marched joined carrying its
  walk count and a plain roster record naming both
  loaded as named and saved them back forever.
  The list is complete now; load and capture join
  strip both through the same seam. An honest
  record stands as control. Pin in test_empire,
  red before green (274 PASS, 1 FAIL to 275/0);
  render tool tools/marchkeys_render.gd. 23 of 23
  suites green, zero script errors (3,166 PASS
  counted suite by suite); eyes map both
  orientations, Day 1 Move 30, objective chip
  whole, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Workers are earned at load too 2026-12-29
  (watchdog): empire-runs-itself audit. Every
  battle-minted key left the roster, but the load
  rejoin read assignments straight off the record,
  so a lone starter saved as working (mangled save)
  posted itself to the kitchen with no capture ever
  earned, past the FB-21 gate assign_to_work pays.
  The rejoin pays the same gate; locked lands in
  the squad. An earned two-creature roster keeps
  its worker as control. Pin in test_empire, red
  before green (275 PASS, 1 FAIL to 276/0); render
  tool tools/earnedpost_render.gd. 23 of 23 suites
  green, zero script errors (3,167 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, Ember Pup in squad beside the avatar,
  buttons whole. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Ascension wins are earned at load too 2026-12-29
  (watchdog): empire-runs-itself audit. Workers
  rejoined only past their gate, but ascension_wins
  loaded as named, so a record naming five wins
  (mangled save) with no stronghold claimed stood
  past the Spire gate both strongholds pay: the
  objective skipped the first Spire win and the
  sealed Spire's squad parity flipped on wins nobody
  fought. A win only lands through the gated resolve
  and strongholds never unclaim, so wins stand only
  where the Spire stands open. An earned record with
  both strongholds claimed keeps its wins as control.
  Pin in test_empire, red before green (276 PASS, 1
  FAIL to 277/0); render tool
  tools/ascension_render.gd. 23 of 23 suites green,
  zero script errors (3,168 PASS counted suite by
  suite); eyes map both orientations, Day 1 Move 30,
  objective chip whole, Fight dimmed. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Cores and catalysts are earned at load too
  2026-12-29 (watchdog): empire-runs-itself
  audit. Ascension wins stood only past the
  Spire gate, but the pantry loaded as named,
  so a record naming five Heirloom Cores and
  five Pristine Catalysts (mangled save) with
  no stronghold claimed paid for Forbidden
  fusions and tier 3 grafts nobody earned.
  The only sources are the first stronghold
  (one Core) and each Spire win (one of each),
  strongholds never unclaim, and spending only
  lowers the count, so the pantry stands at
  most at what was ever paid; one claimed hold
  keeps its one Core and no Catalyst, an
  earned record at the bound stands as
  control. The save round-trip pin hand-set
  two Cores with nothing earned; restated to
  the ruling, it earns them first. Pin in
  test_empire, red before green (277 PASS, 1
  FAIL to 278/0); render tool
  tools/corebound_render.gd. 23 of 23 suites
  green, zero script errors (3,169 PASS
  counted suite by suite); eyes map both
  orientations, Day 1 Move 30, no Core or
  Catalyst chip, Fight dimmed. INDEX
  regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Tier 4 is earned at load too 2026-12-29
  (watchdog): empire-runs-itself audit. Cores and
  catalysts stood at what was ever paid, but a
  roster record naming tier 4 (mangled save) with
  no Spire win stood at the cap anyway, reading
  six gambit lines and rank 4 work nobody earned.
  Tier 4 only lands from two tier 3s paying a
  Pristine Catalyst, and a Catalyst only lands
  from a Spire win, so with no win the record
  stands at tier 3, the most fusion alone pays; a
  tier 3 with no win and a tier 4 past a win stand
  as controls. The creature-fields pin hand-set
  tier 99 with nothing earned; restated to earn
  its cap first, no floor lowered. Pin in
  test_empire, red before green (278 PASS, 1 FAIL
  to 279/0); render tool tools/apex_render.gd.
  23 of 23 suites green, zero script errors
  (3,170 PASS counted suite by suite); eyes map
  both orientations, Day 1 Move 30, objective
  chip whole, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Forbidden is earned at load too 2026-12-29
  (watchdog): empire-runs-itself audit. Tier 4
  stood only past a Spire win, but a roster record
  naming a Forbidden pair (mangled save) with no
  stronghold claimed wore Blood Furnace anyway,
  gold vein and all. First obtain costs an
  Heirloom Core, a Core only lands from the first
  stronghold or a Spire win, and strongholds never
  unclaim, so where no Core was ever paid the
  forbidden second leaves; signature, immunity,
  and vein restate, and the second's job leaves
  with it. A plain pair with nothing claimed and
  a Forbidden pair past one claimed hold stand as
  controls. Pin in test_empire, red before green
  (279 PASS, 1 FAIL to 280/0); render tool
  tools/furnace_render.gd. 23 of 23 suites green,
  zero script errors (3,171 PASS counted suite by
  suite); eyes map both orientations, Day 1 Move
  30, objective chip whole, Fight dimmed. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- The watch stands only where it stands
  2026-12-29 (watchdog): empire-runs-itself audit.
  Forbidden stood only past a paid Core, but a
  node's guarded and guard_name loaded as named,
  so a claimed farmstead naming guarded "yes" with
  a dict for a name (mangled save) crashed the
  preview, and an unclaimed sawmill, a raided
  mine, and a den each wore a watch no Fang post
  can stand. Guarded stands only as a real bool
  on a claimed, unraided resource node, the name
  only as text beside it; a real post covering
  the farmstead stands as control. Pin in
  test_expedition, red before green (script error
  abort to 198/0); render tool
  tools/watchstands_render.gd. 23 of 23 suites
  green, zero script errors (3,172 PASS counted
  suite by suite); eyes map both orientations,
  Day 1 Move 30, Sawmill chip whole, Fight
  dimmed. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- The ground under your feet stands explored
  2026-12-29 (watchdog): empire-runs-itself audit.
  Explored healed to real cells, but a partial
  record (mangled save) left the warband standing
  in fog on Continue, its own hex unseen until the
  next march revealed it. Load reveals around the
  warband like marching does; far country stays
  fogged. The junk-explored pin counted cells
  exactly; restated to the ruling, kept cell and
  home reveal stand, junk still gone. Pin in
  test_empire, red before green (280 PASS, 1 FAIL
  to 281/0); render tool tools/fogfeet_render.gd.
  23 of 23 suites green, zero script errors (3,173
  PASS counted suite by suite); eyes map both
  orientations, Day 1 Move 30, objective chip
  whole, Fight dimmed, lit ground in fog. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Borrowed identity leaves at load too
  2026-12-29 (watchdog): empire-runs-itself audit.
  The capture gate refuses a foe wearing your id
  or a warlord's, but load repaired only duplicates
  inside the roster, so a record naming
  player_avatar (mangled save) marched beside you
  under one id, fighter naming reaching only the
  first, and a wl_ record did the same at a
  stronghold. Your id stands taken before the
  roster reads and a warlord prefix renames off
  the reserved shape; an honest id stands and the
  next battle fields every id once. Pin in
  test_empire, red before green (281 PASS, 1 FAIL
  to 282/0); render tool
  tools/borrowedload_render.gd. 23 of 23 suites
  green, zero script errors (3,174 PASS counted
  suite by suite); eyes map both orientations,
  Day 1 Move 30, objective chip whole, Fight
  dimmed. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Parents retire in pairs at full bond
  2026-12-29 (watchdog): empire-runs-itself audit.
  Codex rows stood as named real creatures, but
  fusion refuses a parent under full bond and
  confirm retires exactly two, so a lone unbonded
  row (mangled save) unlocked gambits and workers
  before any capture. Full-bond parents stand in
  complete pairs only; an incomplete tail leaves.
  The old codex pin hand-set one unbonded parent;
  restated to the ruling, it retires a pair. Pin
  in test_empire, red before green (282 PASS, 1
  FAIL to 283/0); render tool
  tools/retiredpair_render.gd. 23 of 23 suites
  green, zero script errors (3,120 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, Ember Pup in squad beside the avatar,
  buttons whole. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Starter plots never lock 2026-12-29
  (watchdog): empire-runs-itself audit. Parents
  retired in pairs at full bond, but heal_plots
  trusted a bool unlocked as named, so a record
  naming the starter four locked (mangled save)
  refused the first till and charged wood for
  ground already yours; clearing only ever
  unlocks and the first four stand open from
  Minute 1. Starter ground heals open and the
  core read pays the same truth; a cleared fifth
  plot stands open and a locked sixth stands
  locked as controls. The plots pin hand-locked
  starter plot 1; restated to the ruling, the
  locked-mid-harvest row stands at plot 4. Pin
  in test_homestead, red before green (186 PASS,
  1 FAIL to 187/0); render tool
  tools/starterplots_render.gd. 23 of 23 suites
  green, zero script errors (3,121 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, Ember Pup in squad beside the avatar,
  buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Eggs waiting stand at three a day laid
  2026-12-29 (watchdog): empire-runs-itself audit.
  Starter plots never locked, but heal_hens clamped
  eggs waiting to the pantry range, so a day 1
  record naming a million waiting (mangled save)
  collected a pantry nobody laid. A hen lays three
  a day, so waiting stands at most at three a day
  for every day lived; a day 20 hen honestly
  holding fifty uncollected stands as control.
  The hens pin named 999999 waiting on day 1;
  restated to the ruling, it stands at three.
  Pin in test_homestead, red before green (187
  PASS, 1 FAIL to 188/0); render tool
  tools/eggday_render.gd. 23 of 23 suites green,
  zero script errors (3,122 PASS counted suite by
  suite); eyes farm both orientations, Day 1,
  Ember Pup in squad beside the avatar, hens in
  the coop, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Bond stands at nights lived 2026-12-30
  (watchdog): empire-runs-itself audit. Eggs
  waiting stood at three a day laid, but roster
  bond clamped only to the cap, so a day 1 record
  naming two full-bond creatures (mangled save)
  stood ready to fuse before a single favorite
  meal was ever fed. Bond grows one a night and
  never past full, so it stands at most at the
  nights lived; a day 4 pair honestly at full
  bond stands as control. The creature-fields
  and battle-shaped pins hand-set bond with no
  nights lived; restated to the ruling, they
  earn their nights first. Pin in test_empire,
  red before green (283 PASS, 1 FAIL to 284/0);
  render tool tools/bondnights_render.gd. 23 of
  23 suites green, zero script errors (3,178 PASS
  counted suite by suite); eyes farm both
  orientations, Day 1, both pups beside the
  avatar, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Retired parents stand at nights lived
  2026-12-30 (watchdog): empire-runs-itself
  audit. Roster bond stood at nights lived, but
  a day 1 record naming a full-bond codex pair
  (mangled save) unlocked gambits and workers
  before any parent could have bonded, let
  alone fused. Parents retire only at full
  bond, three nights in, so before day 4 the
  codex stands empty; a day 4 pair stands as
  control. The codex, retired-pair, and save
  round-trip pins hand-set a codex with no
  nights lived; restated to the ruling, they
  earn their nights first. Pin in test_empire,
  red before green (284 PASS, 1 FAIL to
  285/0); render tool tools/codexnights_render.gd.
  23 of 23 suites green, zero script errors
  (3,179 PASS counted suite by suite); eyes
  farm both orientations, Day 1, Ember Pup
  beside the avatar, buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Tier stands at nights lived 2026-12-30
  (watchdog): retired parents stood at nights
  lived, but a day 1 record naming a tier 3
  chimera (mangled save) stood fused twice
  before any parent could have bonded. A tier
  up needs two full-bond parents and the child
  starts bond at zero, so tier 2 lands day 4 at
  earliest and tier 3 day 7; the record stands
  at the tier nights paid, and a drop to tier 1
  sheds second bloodline, signature, lineage,
  look, and the second's job. The parts,
  identity, apex, and furnace pins hand-set
  tiers with no nights lived; restated to the
  ruling, they earn their nights first. Pin in
  test_empire, red before green (285 PASS, 1
  FAIL to 286/0); render tool
  tools/tiernights_render.gd. 23 of 23 suites
  green, zero script errors (3,180 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, Early beside the avatar, buttons whole.
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- The road stands at days marched 2026-12-30
  (watchdog): empire-runs-itself audit. Tier
  stood at nights lived, but a day 1 record
  naming the warband at the Spire with both
  strongholds claimed (mangled save) stood 180
  hexes east before a single march, Spire open.
  A day marches 30 move and every hex costs at
  least one, so ground past 30 a day from home
  was never reached: the warband heals home and
  the claim leaves with its watch and raid,
  before every earn bound below reads the map.
  The empire day settles early off both records.
  Day 6 at the same ground stands as control.
  The round-trip, ascension, core, furnace, and
  fog pins hand-set claimed strongholds or far
  ground with no march lived; restated to the
  ruling, they earn their road first. Pin in
  test_empire, red before green (286 PASS, 1
  FAIL to 287/0); render tool
  tools/roadmarch_render.gd. 23 of 23 suites
  green, zero script errors (3,126 PASS counted
  suite by suite); eyes map both orientations,
  Day 1 Move 30 at the Homestead, objective
  chip whole, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Fog stands at days marched 2026-12-30
  (watchdog): empire-runs-itself audit. The road
  stood at days marched, but a day 1 record naming
  the Spire explored (mangled save) lifted the fog
  180 hexes east before a single march. A day
  marches 30 move and sight reaches four past the
  last step, so ground past that a day from home
  was never seen and leaves the explored set; near
  ground stands, and day 6 at the same far ground
  stands as control. The junk-explored pin named a
  far cell as kept; restated to the ruling, its
  kept cell stands on day 1 sight ground. Pin in
  test_empire, red before green (287 PASS, 1 FAIL
  to 288/0); render tool tools/fogroad_render.gd.
  23 of 23 suites green, zero script errors (3,127
  PASS counted suite by suite); eyes map both
  orientations, Day 1 Move 30 at the Homestead,
  objective chip whole, Fight dimmed. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Taken caches stand at days marched 2026-12-30
  (watchdog): empire-runs-itself audit. Fog stood
  at days marched, but a day 1 record naming a far
  cache taken (mangled save) emptied ground no
  march ever stepped on, so it never paid when the
  road reached it. A cache pays only stepped on
  and a day marches 30 move, so taken past that a
  day from home leaves; near ground stands, and
  day 6 at the same far cache stands as control.
  Pin in test_empire, red before green (288 PASS,
  1 FAIL to 289/0); render tool
  tools/cacheroad_render.gd. 23 of 23 suites
  green, zero script errors (3,183 PASS counted
  suite by suite); eyes map both orientations,
  Day 1 Move 30, objective chip whole, Fight
  dimmed. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Eggs waiting survive Continue at days lived
  2026-12-30 (watchdog): empire-runs-itself audit.
  Eggs waiting stood at three a day laid, but load
  healed the hens before the farm clock read its
  day, so an honest day 20 hen holding fifty
  uncollected clamped to the day 1 bound of three
  on every Continue; the earlier pin set the clock
  by hand and never crossed load. The farm clock
  pays the settled empire day before the hens heal;
  a day 1 record naming a million waiting still
  stands at three as control. Pin in test_empire,
  red before green (289 PASS, 1 FAIL to 290/0);
  render tool tools/eggload_render.gd. 23 of 23
  suites green, zero script errors (3,184 PASS
  counted suite by suite); eyes farm both
  orientations, Day 20, hens in the coop, Ember Pup
  beside the avatar, buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Growth stands at seconds lived 2026-12-30
  (watchdog): empire-runs-itself audit. Eggs
  waiting survived Continue at days lived, but
  plot growth clamped only to the crop's own
  time, so a day 1 record naming ready wheat
  and full-grown ember (mangled save) harvested
  a field nobody grew. Growth pays at most a
  second a second from Minute 1, so it stands
  at most at the seconds lived and a ready crop
  short of its time stands growing; a day 3
  field honestly ready stands as control. Pin
  in test_empire, red before green (290 PASS,
  1 FAIL to 291/0); render tool
  tools/growthlived_render.gd. 23 of 23 suites
  green, zero script errors (3,185 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, sprouts in the first plots, Ember Pup
  beside the avatar, buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Kitchen stands at seconds lived 2026-12-30
  (watchdog): empire-runs-itself audit. Growth
  stood at seconds lived, but station progress
  clamped only to the recipe's own time, so a
  day 1 record at second zero naming the mill
  and oven a breath from done (mangled save)
  finished both on the first tick, meals nobody
  cooked. Progress pays at most a second a
  second from Minute 1, so it stands at most
  at the seconds lived; a kitchen honestly two
  minutes in stands as control. Pin in
  test_empire, red before green (291 PASS, 1
  FAIL to 292/0); render tool
  tools/kitchenlived_render.gd. 23 of 23 suites
  green, zero script errors (3,131 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, Ember Pup beside the avatar, hens in
  the coop, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Hunt stands at seconds lived 2026-12-30
  (watchdog): empire-runs-itself audit. Kitchen
  stood at seconds lived, but hunt_timer clamped
  only inside its day, so a day 1 record at second
  zero naming a hunter a breath from done (mangled
  save) paid meat on the first step, a hunt nobody
  hunted. The timer pays at most a second a second
  from Minute 1, so it stands at most at the
  seconds lived; a hunter honestly six minutes in
  stands as control. The day-state pin hand-set a
  360 timer with no seconds lived; restated to the
  ruling, it earns its seconds first. Pin in
  test_empire, red before green (292 PASS, 1 FAIL
  to 293/0); render tool tools/huntlived_render.gd.
  23 of 23 suites green, zero script errors (3,132
  PASS counted suite by suite); eyes farm both
  orientations, Day 1, Earlyhunt beside the avatar,
  hens in the coop, buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Laying stands at seconds lived 2026-12-30
  (watchdog): empire-runs-itself audit. Hunt
  stood at seconds lived, but egg_timer clamped
  only inside one laying cycle, so a day 1
  record at second zero naming a hen a breath
  from laying (mangled save) laid on the first
  step, an egg nobody waited for. The timer
  pays at most a second a second from Minute 1,
  so it stands at most at the seconds lived; a
  hen honestly two minutes in stands as
  control. Pin in test_empire, red before green
  (293 PASS, 1 FAIL to 294/0); render tool
  tools/egglived_render.gd. 23 of 23 suites
  green, zero script errors (3,133 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, hens in the coop, Ember Pup beside the
  avatar, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Pantry eggs stand at days laid 2026-12-30
  (watchdog): empire-runs-itself audit. Laying
  stood at seconds lived and eggs waiting at
  three a day a hen, but pantry eggs loaded as
  named, so a day 1 record naming a million eggs
  (mangled save) cooked omelets nobody laid.
  Hens are the only egg source and four hens lay
  twelve a day, so the pantry stands at most at
  twelve a day lived; a day 20 pantry honestly
  holding fifty stands as control. Pin in
  test_empire, red before green (294 PASS, 1 FAIL
  to 295/0); render tool tools/eggpantry_render.gd.
  23 of 23 suites green, zero script errors
  (3,189 PASS counted suite by suite); eyes farm
  both orientations, Day 1, hens in the coop,
  Ember Pup beside the avatar, buttons whole.
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock pending,
  not built unasked), then item 9 endgame locks.
- Pantry meals stand at bakes lived 2026-12-30
  (watchdog): empire-runs-itself audit. Pantry
  eggs stood at days laid, but cooked meals
  loaded as named, so a day 1 record naming a
  million bread and omelets (mangled save) fed
  favorites nobody baked. The one oven is the
  only meal source and a bake takes sixty
  seconds of the 720-second day, so meals stand
  at most at twelve a day lived across every
  meal; a day 20 pantry honestly holding a
  hundred stands as control. Pin in test_empire,
  red before green (295 PASS, 1 FAIL to 296/0);
  render tool tools/mealpantry_render.gd. 23 of
  23 suites green, zero script errors (3,135
  PASS counted suite by suite); eyes farm both
  orientations, Day 1, Bread 12, Meals 12, hens
  in the coop, Ember Pup beside the avatar,
  buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Pantry flour stands at grinds lived 2026-12-30
  (watchdog): empire-runs-itself audit. Pantry
  meals stood at bakes lived, but flour loaded as
  named, so a day 1 record naming a million flour
  (mangled save) baked bread nobody ground. The
  one mill is the only flour source and a grind
  takes MILL_SECONDS of the 720-second day, so
  flour stands at most at twenty-four a day lived;
  a day 20 pantry honestly holding a hundred stands
  as control. Pin in test_empire, red before green
  (296 PASS, 1 FAIL to 297/0); render tool
  tools/flourpantry_render.gd. 23 of 23 suites
  green, zero script errors (3,136 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, hens in the coop, Ember Pup beside the
  avatar, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Pantry crops stand at harvests lived 2026-12-30
  (watchdog): empire-runs-itself audit. Pantry
  flour stood at grinds lived, but wheat, turnips,
  and ember peppers loaded as named, so a day 1
  record naming a million of each (mangled save)
  milled and cooked a harvest nobody grew. Harvest
  is the only crop source: sixteen plots at most,
  two a harvest, wheat and turnip a day to grow
  and ember two, so crops stand at most at
  thirty-two, thirty-two, and sixteen a day lived;
  a day 20 pantry honestly holding a hundred of
  each stands as control. Pin in test_empire, red
  before green (297 PASS, 1 FAIL to 298/0); render
  tool tools/croppantry_render.gd. 23 of 23 suites
  green, zero script errors (3,192 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, hens in the coop, Ember Pup beside the
  avatar, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Pantry seeds stand at harvests lived 2026-12-30
  (watchdog): empire-runs-itself audit. Pantry crops
  stood at harvests lived, but wheat, turnip, and
  ember seeds loaded as named, so a day 1 record
  naming a million of each (mangled save) sowed a
  field nobody seeded. Seed sources are the starter
  grant, one seed back a harvest across sixteen
  plots, and the two farmsteads paying two wheat
  seed a day, so seeds stand at most at the grant
  plus twenty, sixteen, and eight a day lived; a
  day 20 pantry honestly holding a hundred of each
  stands as control. Pin in test_empire, red before
  green (298 PASS, 1 FAIL to 299/0); render tool
  tools/seedpantry_render.gd. 23 of 23 suites
  green, zero script errors (3,138 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, Seed 28, hens in the coop, Ember Pup
  beside the avatar, buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Pantry timber stands at caches taken 2026-12-30
  (watchdog): empire-runs-itself audit. Pantry seeds
  stood at harvests lived, but wood, fiber, and
  stone loaded as named, so a day 1 record naming a
  million of each (mangled save) crafted nets and
  cleared plots nobody gathered for. Sources are
  caches stepped on at two apiece, read off the
  healed taken record, and node yields off the
  specs, so each stands at most at what the record
  and days lived paid; a day 20 pantry honestly
  holding fifty of each stands as control. Pin in
  test_empire, red before green (299 PASS, 1 FAIL
  to 300/0); render tool tools/timberpantry_render.gd.
  23 of 23 suites green, zero script errors (3,139
  PASS counted suite by suite); eyes map both
  orientations, Day 1 Move 30, Wood 6 Fiber 4
  Stone 6, Fight dimmed; landscape Stone label
  clips behind Fight when stone stands above zero,
  pre-existing, not this slice. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Pantry nets stand at timber paid 2026-12-30
  (watchdog): empire-runs-itself audit. Pantry
  timber stood at caches taken, but nets loaded
  as named, so a day 1 record naming a million
  nets (mangled save) netted every den nobody
  crafted for. Nets are the starter three plus
  one crafted per wood and fiber ever paid, so
  they stand at most at three plus the lesser
  timber bound; a day 20 pantry honestly holding
  fifty stands as control. Pin in test_empire,
  red before green (300 PASS, 1 FAIL to 301/0);
  render tool tools/netpantry_render.gd. 23 of
  23 suites green, zero script errors (3,195 PASS
  counted suite by suite); eyes map both
  orientations, Day 1 Move 30, Nets 7, Fight
  dimmed, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Cleared plots stand at timber paid 2026-12-30
  (watchdog): empire-runs-itself audit. Pantry nets
  stood at timber paid, but plot unlocks loaded as
  named, so a day 1 record naming all sixteen plots
  cleared and ready (mangled save) farmed ground
  nobody cleared. Clearing past the starter four
  costs CLEAR_WOOD_COST wood a plot and wood only
  ever paid what the timber bound paid, so cleared
  ground stands at most at that bound over the
  cost, first plots in field order standing, ground
  past it locked and bare; a day 20 field honestly
  cleared stands as control. Pin in test_empire,
  red before green (301 PASS, 1 FAIL to 302/0);
  render tool tools/clearpantry_render.gd. 23 of 23
  suites green, zero script errors (3,196 PASS
  counted suite by suite); eyes farm both
  orientations, Day 1, seven plots open, rest
  locked, hens in the coop, Ember Pup beside the
  avatar, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Kitchen queue stands at bakes lived 2026-12-30
  (watchdog): empire-runs-itself audit. Pantry meals
  stood at bakes lived, but station queues loaded as
  named, so a day 1 record naming a thousand bread
  and flour queued (mangled save) baked and milled
  work nobody paid for, past the pantry bounds. The
  one oven bakes twelve a day and the one mill
  grinds twenty-four, so each queue stands at most
  at a day's work a day lived, head standing; a day
  20 queue honestly holding fifty stands as control.
  Pin in test_empire, red before green (302 PASS, 1
  FAIL to 303/0); render tool
  tools/queuepantry_render.gd. 23 of 23 suites
  green, zero script errors (3,197 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, hens in the coop, Ember Pup beside the
  avatar, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Resource chips stand clear of buttons 2026-12-30
  (watchdog): map bar audit, closing the timber
  slice's noted clip. Landscape one row left 500px
  for chips, so Stone, the fourth chip, slid behind
  Fight and Cores/Catalysts hid under the buttons;
  six chips clipped off portrait's edge too. Past
  one row the landscape bar stacks like portrait
  (bar and Menu wide rects restate with it), and
  portrait chips shrink to fit their row, words
  whole; three chips keep the pinned one row as
  control. Pin in test_maplove, red before green
  (1 FAIL to 84/0); render tool
  tools/chipbar_render.gd. 23 of 23 suites green,
  zero script errors (3,198 PASS counted suite by
  suite); eyes map both orientations, all six chips
  whole, buttons clear. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Roster stands at nets paid 2026-12-30
  (watchdog): empire-runs-itself audit. Pantry nets
  stood at timber paid, but the roster loaded as
  named, so a day 1 record naming fifty creatures
  (mangled save) fielded a workforce nobody netted.
  Every capture spends a thrown net, nets are the
  starter three plus one crafted per wood and fiber
  ever paid, and fusion only shrinks the roster, so
  it stands at most at the starter plus the nets
  ever paid, first in roster order standing; a day
  20 roster honestly holding fifty stands as
  control. Pin in test_empire, red before green
  (303 PASS, 1 FAIL to 304/0); render tool
  tools/crowdpantry_render.gd. 23 of 23 suites
  green, zero script errors (3,199 PASS counted
  suite by suite); eyes map both orientations,
  Day 1 Move 30, roster 8, chips and buttons whole.
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Next in item
  8: patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Codex stands at captures paid 2026-12-30
  (watchdog): empire-runs-itself audit. Roster
  stood at nets paid, but the codex loaded as
  named, so a day 4 record naming fifty retired
  parents (mangled save) kept a lineage nobody
  fused. Every fusion retires two parents and
  shrinks the roster by one, captures are the
  only roster source past the starter, and
  captures stand at nets paid, so retired
  parents stand at most at twice the roster the
  nets paid for less the roster still standing,
  first pairs standing; a day 20 codex honestly
  holding fifty stands as control. Pin in
  test_empire, red before green (304 PASS, 1
  FAIL to 305/0); render tool
  tools/codexpantry_render.gd. 23 of 23 suites
  green, zero script errors (3,200 PASS counted
  suite by suite); eyes map both orientations,
  Day 4 Move 30, chips and buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock pending,
  not built unasked), then item 9 endgame locks.
- Gambit lines stand at lines earned 2026-12-30
  (watchdog): codex stood at captures paid, but a
  roster record's program loaded as named up to
  six lines, so a day 1 creature (mangled save)
  carried a full program past its two earned
  lines, locked only until bond and tier grew,
  then woke as lines nobody wrote, the wake the
  capture gate already refuses. The editor adds
  no line past the cap and the cap only grows,
  so lines past the healed cap leave, first
  lines standing; a day 4 full-bond creature
  honestly holding three stands as control, and
  the shape pin's six-line creature now stands
  at day 20 tier 4 full bond past a Spire win
  where six are earned. Pin in test_empire, red
  before green (305 PASS, 1 FAIL to 306/0);
  render tool tools/programearned_render.gd.
  23 of 23 suites green, zero script errors
  (3,201 PASS counted suite by suite); eyes map
  both orientations, Day 1 Move 30, chips and
  buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Tier 1 stats stand at the species roll 2026-12-30
  (watchdog): gambit lines stood at lines earned, but
  a tier 1 record's stats loaded as named up to four
  times base, so a day 1 creature (mangled save)
  fought at a fused elder's strength before a single
  level. A tier 1 never fused: its stats are its
  species base rolled at most a tenth over, grown
  three percent a level past the first, speed never
  grown; fused tiers keep the wider cap their
  generations can honestly reach. A level 10 Thorn
  Hare honestly holding the grown roll stands as
  control; the battle-shape pin restated to the
  ruling (shaped power 44, honest briar at stats a
  tier 1 level 3 can carry), no floor lowered. Pin
  in test_empire, red before green (306 PASS, 1 FAIL
  to 307/0); render tool tools/statroll_render.gd.
  23 of 23 suites green, zero script errors (3,202
  PASS counted suite by suite); eyes map both
  orientations, Day 1 Move 30, chips and buttons
  whole, Fight dimmed. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Pantry meat stands at kills and hunts lived
  2026-12-30 (watchdog): empire-runs-itself audit.
  Tier 1 stats stood at the species roll, but raw
  meat loaded as named, so a day 1 record naming a
  million meat (mangled save) roasted favorites
  nobody killed or hunted. Meat pays only from foes
  fielded, read off the specs with warlord squads
  fielding three, and a hunter's rank a day across
  the roster the nets paid for, rank at most five,
  so it stands at most at what the days lived could
  have paid; a day 20 pantry honestly holding fifty
  stands as control. Pin in test_empire, red before
  green (307 PASS, 1 FAIL to 308/0); render tool
  tools/meatpantry_render.gd. 23 of 23 suites green,
  zero script errors (3,203 PASS counted suite by
  suite); eyes map both orientations, Day 1 Move 30,
  chips and buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Pantry and waiting eggs stand at days laid
  together 2026-12-30 (watchdog): empire-runs-itself
  audit. Pantry meat stood at kills and hunts lived,
  but pantry eggs and eggs waiting each stood at
  days laid in full, so a day 1 record naming
  twelve in the pantry beside twelve waiting
  (mangled save) held twenty-four eggs four hens
  laid at most twelve of. Waiting stands, the
  pantry stands at what is left of what the hens
  laid; a day 20 pantry honestly holding fifty
  beside twelve waiting stands as control. Pin in
  test_empire, red before green (308 PASS, 1 FAIL
  to 309/0); render tool tools/eggboth_render.gd.
  23 of 23 suites green, zero script errors (3,204
  PASS counted suite by suite); eyes farm both
  orientations, Day 1, hens in the coop, Ember Pup
  beside the avatar, buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Pantry timber stands at timber spent together
  2026-12-30 (watchdog): empire-runs-itself audit.
  Pantry and waiting eggs stood at days laid
  together, but pantry timber, nets, and cleared
  plots each stood at timber paid in full, so a
  day 1 record naming six wood, four fiber, seven
  nets, and every plot cleared (mangled save)
  spent the same timber three times. Nets past
  the starter three were crafted from it and
  cleared ground past the starter four was paid
  from it, so nets and cleared ground stand and
  the pantry stands at what is left; a day 20
  pantry honestly holding fifty of each beside
  seven nets and a cleared field stands as
  control. Pin in test_empire, red before green
  (309 PASS, 1 FAIL to 310/0); render tool
  tools/timberboth_render.gd. 23 of 23 suites
  green, zero script errors (3,205 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, cleared ground standing, hens in the
  coop, Ember Pup beside the avatar, buttons
  whole. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Pantry eggs stand at eggs cooked together
  2026-12-30 (watchdog): empire-runs-itself audit.
  Pantry and waiting eggs stood at days laid
  together, but eggs already cooked into held
  meals and spent into the oven queue drew the
  same hens again, so a day 1 record naming
  twelve pantry eggs beside four omelets, two
  elixirs, and an omelet queued (mangled save)
  held twenty-four eggs four hens laid at most
  twelve of. Queueing spends its inputs at the
  tap, so cooked and queued eggs are laid eggs
  already spent, read off the recipes; they stand
  and the pantry stands at what is left, after
  meals and queue stand at their own bounds; a
  day 20 pantry honestly holding fifty beside
  the same cooking stands as control. Pin in
  test_empire, red before green (310 PASS, 1 FAIL
  to 311/0); render tool tools/eggcooked_render.gd.
  23 of 23 suites green, zero script errors
  (3,206 PASS counted suite by suite); eyes farm
  both orientations, Day 1, Meals 6, hens in the
  coop, Ember Pup beside the avatar, buttons
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next
  in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Pantry flour stands at flour baked together
  2026-12-30 (watchdog): empire-runs-itself audit.
  Pantry eggs stood at eggs cooked together, but
  flour already baked into held bread and spent
  into the oven queue drew the same mill again,
  so a day 1 record naming twenty-four flour
  beside eight bread and four bread queued
  (mangled save) held thirty-six flour the one
  mill ground at most twenty-four of. Queueing
  spends its inputs at the tap, so baked and
  queued flour is ground flour already spent,
  read off the recipes; it stands and the pantry
  stands at what is left, after meals and queue
  stand at their own bounds; a day 20 pantry
  honestly holding fifty beside the same baking
  stands as control. Pin in test_empire, red
  before green (311 PASS, 1 FAIL to 312/0);
  render tool tools/flourbaked_render.gd. 23 of
  23 suites green, zero script errors (3,207 PASS
  counted suite by suite); eyes farm both
  orientations, Day 1, Bread 8, Meals 8, hens in
  the coop, Ember Pup beside the avatar, buttons
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next
  in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Pantry wheat stands at wheat milled together
  2026-12-30 (watchdog): empire-runs-itself audit.
  Pantry flour stood at flour baked together, but
  wheat already milled into held flour, baked into
  held bread, and spent into both queues drew the
  same harvest again, so a day 1 record naming
  thirty-two wheat beside twelve flour, eight
  bread, four bread queued, and four flour queued
  (mangled save) held sixty wheat sixteen plots
  harvested at most thirty-two of. Queueing spends
  its inputs at the tap, so held, baked, and
  queued flour and queued milling are harvested
  wheat already spent, read off the recipes; they
  stand and the pantry stands at what is left of
  the harvest, after flour, meals, and queues
  stand at their own bounds; a day 20 pantry
  honestly holding fifty beside the same milling
  stands as control. Pin in test_empire, red
  before green (312 PASS, 1 FAIL to 313/0);
  render tool tools/wheatmilled_render.gd. 23 of
  23 suites green, zero script errors (3,208 PASS
  counted suite by suite); eyes farm both
  orientations, Day 1, Bread 8, Meals 8, hens in
  the coop, Ember Pup beside the avatar, buttons
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next
  in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Pantry turnips stand at turnips cooked together
  2026-12-30 (watchdog): empire-runs-itself audit.
  Pantry wheat stood at wheat milled together, but
  turnips already cooked into held stew and elixir
  and spent into the oven queue drew the same
  harvest again, so a day 1 record naming
  thirty-two turnips beside eight stew, four
  elixirs, and two stew queued (mangled save) held
  fifty-six turnips sixteen plots harvested at
  most thirty-two of. Queueing spends its inputs
  at the tap, so cooked and queued turnips are
  harvested turnips already spent, read off the
  recipes; they stand and the pantry stands at
  what is left of the harvest, after meals and
  queue stand at their own bounds; a day 20 pantry
  honestly holding fifty beside the same cooking
  stands as control. Pin in test_empire, red
  before green (313 PASS, 1 FAIL to 314/0);
  render tool tools/turnipcooked_render.gd. 23 of
  23 suites green, zero script errors (3,153 PASS
  counted suite by suite); eyes farm both
  orientations, Day 1, Meals 12, hens in the
  coop, Ember Pup beside the avatar, buttons
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next
  in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Pantry ember peppers stand at peppers cooked
  together 2026-12-30 (watchdog): empire-runs-itself
  audit. Pantry turnips stood at turnips cooked
  together, but peppers already cooked into held
  skewers and spent into the oven queue drew the
  same harvest again, so a day 1 record naming
  sixteen peppers beside eight skewers and two
  skewers queued (mangled save) held twenty-six
  peppers sixteen plots harvested at most sixteen
  of. Queueing spends its inputs at the tap, so
  cooked and queued peppers are harvested peppers
  already spent, read off the recipes; they stand
  and the pantry stands at what is left of the
  harvest, after meals and queue stand at their
  own bounds; a day 20 pantry honestly holding
  fifty beside the same cooking stands as control.
  Pin in test_empire, red before green (314 PASS,
  1 FAIL to 315/0); render tool
  tools/peppercooked_render.gd. 23 of 23 suites
  green, zero script errors (3,154 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, Meals 8, hens in the coop, Ember Pup
  beside the avatar, buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Pantry meat stands at meat cooked together
  2026-12-30 (watchdog): empire-runs-itself audit.
  Pantry ember peppers stood at peppers cooked
  together, but meat already cooked into held
  roast and skewers and spent into the oven queue
  drew the same kills and hunts again, so a day 1
  record naming eighty-six raw meat beside six
  roast, four skewers, and two roast queued
  (mangled save) held ninety-eight meat kills and
  hunts paid at most eighty-six of. Queueing spends
  its inputs at the tap, so cooked and queued meat
  is killed and hunted meat already spent, read off
  the recipes; it stands and the pantry stands at
  what is left; a day 20 pantry honestly holding
  fifty beside the same cooking stands as control.
  Pin in test_empire, red before green (315 PASS,
  1 FAIL to 316/0); render tool
  tools/meatcooked_render.gd. 23 of 23 suites
  green, zero script errors (3,211 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, Meals 10, hens in the coop, Ember Pup
  beside the avatar, buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Pantry cores and catalysts stand at relics spent
  together 2026-12-30 (watchdog): empire-runs-itself
  audit. Pantry meat stood at meat cooked together,
  but Heirloom Cores and Pristine Catalysts stood at
  what was ever paid in full, so a day 12 record
  naming three Cores and two Catalysts beside three
  distinct Forbidden signatures and a tier 4
  (mangled save) spent the same relics twice. First
  obtain of each Forbidden signature costs a Core
  and a carried signature waives the next, so
  distinct signatures on the roster or retired in
  the codex are Cores already spent; the first tier
  4 costs a Catalyst and a tier 4 graft pays none,
  so any tier 4 standing is one Catalyst already
  spent. The creatures stand and the pantry stands
  at what is left; a record with wins to spare
  holding less than what is left stands as control.
  Pin in test_empire, red before green (316 PASS, 1
  FAIL to 317/0); render tool
  tools/relicspent_render.gd. 23 of 23 suites green,
  zero script errors (3,212 PASS counted suite by
  suite); eyes map both orientations, Day 12 Move
  30, Catalysts 1 chip, buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Pantry seeds stand at seeds sown together
  2026-12-30 (watchdog): empire-runs-itself audit.
  Pantry cores and catalysts stood at relics spent
  together, but pantry seeds stood at harvests
  lived in full beside the field, so a day 1 record
  naming twenty-eight wheat seed, twenty turnip
  seed, and ten ember seed beside two wheat, a
  turnip, and an ember already growing (mangled
  save) held the sown seeds twice. Sowing spends
  the seed at the tap and it stands in the ground
  until harvest returns it, so the field stands and
  the pantry stands at what is left of what was
  paid; a day 20 pantry honestly holding a hundred
  of each beside the same field stands as control.
  Pin in test_empire, red before green (317 PASS, 1
  FAIL to 318/0); render tool
  tools/seedsown_render.gd. 23 of 23 suites green,
  zero script errors (3,213 PASS counted suite by
  suite); eyes farm both orientations, Day 1, Seed
  26, sprouts in the four starter plots, Ember Pup
  beside the avatar, hens in the coop, buttons
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next
  in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Pantry nets stand at nets thrown together
  2026-12-30 (watchdog): empire-runs-itself audit.
  Pantry seeds stood at seeds sown together, but
  pantry nets stood at timber paid in full beside
  the roster, so a day 1 record naming seven nets
  beside four creatures (mangled save) held the
  thrown nets twice. Every capture past the starter
  spends a thrown net and every fusion shrinks the
  roster by one, so the roster past the starter
  plus half the codex is nets already thrown, read
  off healed creatures; failed throws only raise
  what was thrown. The creatures stand and the
  pantry stands at what is left of what was paid;
  a day 20 pantry honestly holding seven beside
  the same roster stands as control. Pin in
  test_empire, red before green (318 PASS, 1 FAIL
  to 319/0); render tool tools/netthrown_render.gd.
  23 of 23 suites green, zero script errors (3,158
  PASS counted suite by suite); eyes map both
  orientations, Day 1 Move 30, Nets 4 chip, buttons
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next
  in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Pantry timber stands at timber thrown together
  2026-12-30 (watchdog): empire-runs-itself audit.
  Pantry nets stood at nets thrown together, but
  pantry timber stood at held nets only, so a day 1
  record naming six wood, four fiber, and four nets
  beside four creatures (mangled save) held the
  timber the thrown nets were crafted from twice.
  Held plus thrown past the starter three is nets
  crafted, a wood and a fiber apiece, read off
  healed creatures; failed throws only raise what
  was crafted. The creatures and nets stand and the
  pantry stands at what is left; a day 20 pantry
  honestly holding fifty of each beside the same
  nets and roster stands as control. Pin in
  test_empire, red before green (319 PASS, 1 FAIL
  to 320/0); render tool
  tools/timberthrown_render.gd. 23 of 23 suites
  green, zero script errors (3,159 PASS counted
  suite by suite); eyes map both orientations,
  Day 1 Move 30, Wood 2, Fiber 0, Nets 4, buttons
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next
  in item 8: patrol earn lock (Micheal lock pending,
  not built unasked), then item 9 endgame locks.
- Cleared plots stand at timber crafted together
  2026-12-30 (watchdog): empire-runs-itself audit.
  Pantry timber stood at timber thrown together, but
  cleared ground stood at wood paid in full beside
  the nets, so a day 1 record naming seven nets and
  three plots cleared past the starter (mangled
  save) spent ten wood of the six ever paid. Nets
  past the starter three were crafted from a wood
  apiece, held and thrown together read off healed
  creatures and capped at the timber ever paid, so
  cleared ground stands at what wood is left; the
  nets stand. A day 20 record honestly holding the
  same nets and ground stands as control. Pin in
  test_empire, red before green (320 PASS, 1 FAIL
  to 321/0); render tool
  tools/clearedcrafted_render.gd. 23 of 23 suites
  green, zero script errors (3,160 PASS counted
  suite by suite); eyes farm both orientations,
  Day 1, hens in the coop, Ember Pup beside the
  avatar, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Fused stats stand at generations lived
  2026-12-30 (watchdog): empire-runs-itself audit.
  Tier 1 stats stood at the species roll, but a
  fused record's stats loaded as named up to four
  times base, so a day 4 tier 2 (mangled save)
  fought at an elder's strength one generation
  in. Every fusion needs two full-bond parents
  and a child starts bond at zero, so generations
  lived are at most a third of the nights; each
  compounds the best species roll by nine levels
  a parent and a fifth a tier up, grafts
  compounding levels alone, speed never past the
  fastest roll. The cap reads the best species
  base per stat, so a stat taken from the other
  parent stands; a day 20 tier 2 honestly holding
  the same numbers stands as control. Stale pin
  restated: creature fields speed 20 to 12, speed
  never scales. Pin in test_empire, red before
  green (321 PASS, 1 FAIL to 322/0); render tool
  tools/fusedstats_render.gd. 23 of 23 suites
  green, zero script errors (3,161 PASS counted
  suite by suite); eyes farm both orientations,
  Day 4, Fen Snail beside the avatar, hens in the
  coop, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Move stands at road marched together
  2026-12-30 (watchdog): empire-runs-itself audit.
  The road stood at days marched and move_left at
  the day's grant, but each paid the same march in
  full, so a day 1 record naming the warband at
  the farmstead with a full thirty move (mangled
  save) marched twenty-two hexes and kept the
  whole purse. Every hex costs at least one and
  end_day is the only refill, so move left stands
  at most at the march the days paid less the
  ground from home; the ground stands, and a day 2
  warband honestly holding the same ground and
  purse stands as control. Pin in test_empire, red
  before green (322 PASS, 1 FAIL to 323/0); render
  tool tools/roadmarched_render.gd. 23 of 23 suites
  green, zero script errors (3,162 PASS counted
  suite by suite); eyes map both orientations,
  Day 1 Move 8 at the Old Farmstead, buttons whole.
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Next in item
  8: patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Taken caches stand at steps marched together
  2026-12-30 (watchdog): empire-runs-itself audit.
  Move stood at road marched together, but taken
  caches stood at days marched by distance only,
  so a day 1 record naming forty caches taken
  (mangled save) emptied forty hexes and paid the
  timber bound for all of them on thirty move.
  A cache pays only stepped on and every hex
  costs at least one, so taken stands at most at
  the steps the days paid, nearest ground
  standing; a day 2 record honestly naming the
  same forty stands as control. Pin in
  test_empire, red before green (323 PASS, 1 FAIL
  to 324/0); render tool tools/cachesteps_render.gd.
  23 of 23 suites green, zero script errors (3,163
  PASS counted suite by suite); eyes map both
  orientations, Day 1 Move 30 at the Homestead,
  buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Explored stands at steps marched together
  2026-12-30 (watchdog): empire-runs-itself audit.
  Fog stood at days marched by distance, but every
  hex inside that reach stood explored in full, so
  a day 1 record naming the whole disc to the fog
  bound (mangled save) lifted fog over ground no
  march ever neared. Fog lifts only around hexes
  stepped on, a day marches MOVE_PER_DAY and every
  hex costs at least one, and one reveal disc holds
  at most sixty-one hexes, so explored stands at
  most at a disc a step plus home, the ground
  under the warband and nearest ground standing;
  a day 2 record honestly naming the same disc
  stands as control. Pin in test_empire, red before
  green (324 PASS, 1 FAIL to 325/0); render tool
  tools/fogsteps_render.gd. 23 of 23 suites green,
  zero script errors (3,220 PASS counted suite by
  suite); eyes map both orientations, Day 1
  Move 30 at the Homestead, buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Claimed ground stands at road marched together
  2026-12-30 (watchdog): explored stood at steps
  marched together, but claimed ground stood at
  days marched by distance only, so a day 3 record
  naming the Sawmill and the Crag Mine claimed
  (mangled save) held both on ninety move when
  the shortest road home through both runs
  ninety-eight. A claim lands standing on the
  place and every hex costs at least one, so
  claimed ground stands only while the shortest
  road through it fits the march the days paid,
  nearest standing, ground past the road leaving
  with its watch and raid; a day 4 record
  honestly naming both stands as control. Stale
  pin restated: the road-march control named both
  strongholds on day 6, but the road through
  both runs 262 hexes, so it stands day 9 now,
  assertions unchanged. Pin in test_empire, red
  before green (325 PASS, 1 FAIL to 326/0);
  render tool tools/claimroad_render.gd. 23 of 23
  suites green, zero script errors (3,221 PASS
  counted suite by suite); eyes map both
  orientations, Day 3 Move 30, buttons whole.
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock pending,
  not built unasked), then item 9 endgame locks.
- Move stands at claimed road together
  2026-12-30 (watchdog): empire-runs-itself audit.
  Move stood at road marched together and claimed
  ground stood at road marched together, but each
  paid the same march in full, so a day 3 record
  naming the Sawmill claimed with the warband back
  at the farmstead and a full thirty move (mangled
  save) held a purse the road home through the
  claim never left: home to Sawmill to farmstead
  runs a hundred hexes on ninety move. A claim
  lands standing on the place and every hex costs
  at least one, so the purse stands at most at
  the march the days paid less the shortest road
  through claimed ground to the ground under the
  warband; the claim and the ground stand, and a
  day 5 record honestly holding the same claim,
  ground, and purse stands as control. Pin in
  test_empire, red before green (326 PASS, 1 FAIL
  to 327/0); render tool
  tools/claimmove_render.gd. 23 of 23 suites
  green, zero script errors (3,222 PASS counted
  suite by suite); eyes map both orientations,
  Day 3 Move 0 at the Old Farmstead, buttons
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next
  in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Move stands at taken caches together
  2026-12-30 (watchdog): empire-runs-itself audit.
  Move stood at claimed road together and taken
  caches at steps marched together, but each paid
  the same march in full, so a day 1 record naming
  thirty caches taken with a full thirty move
  (mangled save) emptied thirty hexes and kept
  the whole purse. A cache pays only stepped on
  and every hex costs at least one, so the purse
  stands at most at the march the days paid less
  the caches taken; the caches stand, and a day 2
  record honestly holding the same caches and
  purse stands as control. Pin in test_empire,
  red before green (327 PASS, 1 FAIL to 328/0);
  render tool tools/cachemove_render.gd. 23 of 23
  suites green, zero script errors (3,223 PASS
  counted suite by suite); eyes map both
  orientations, Day 1 Move 0 at the Homestead,
  buttons whole. INDEX regenerated (370 files).
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Move stands at claimed ground and taken
  caches together 2026-12-30 (watchdog):
  empire-runs-itself audit. Move stood at
  claimed road together and at taken caches
  together, but each paid the same march in
  full, so a day 2 record naming the farmstead
  claimed and five caches taken far north
  (mangled save) kept sixteen move: the claim
  road home runs forty-four and the caches
  number five, yet no road stood on both for
  sixty. Every place stood on hangs off the
  road marched, so the shortest tree through
  home, claimed ground, taken caches, and the
  warband (a hundred here) bounds the road
  from below, and the purse stands at most at
  the march the days paid less that tree; the
  claim and the caches stand, and a day 7
  record honestly holding the same ground,
  caches, and purse stands as control. Pin in
  test_empire, red before green (328 PASS,
  1 FAIL to 329/0); render tool
  tools/claimcache_render.gd. 23 of 23 suites
  green, zero script errors (3,224 PASS counted
  suite by suite); eyes map both orientations,
  Day 2 Move 0 at the Homestead, buttons whole.
  INDEX regenerated (371 files).
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Taken caches stand at claimed ground together
  2026-12-30 (watchdog): empire-runs-itself
  audit. Move stood at claimed ground and taken
  caches together, but the impossible set
  itself stood, so a day 2 record naming the
  farmstead claimed and five caches taken far
  north (mangled save) kept both on sixty move
  when no road stood on both for a hundred.
  Every place stood on hangs off the road
  marched, so taken caches stand only while
  the shortest tree through home, the warband,
  claimed ground, and the caches fits the
  march the days paid, nearest to the road
  standing in one Prim pass; the claim stands,
  caches past the road refill, and the purse
  stands at the claim road home, sixteen. A
  day 7 record honestly holding the same
  ground and caches stands as control. Stale
  pin restated: the claimcache early purse
  stands at sixteen with no caches, not zero
  with five. Pin in test_empire, red before
  green (328 PASS, 2 FAIL to 330/0); render
  tool tools/cacheclaim_render.gd. 23 of 23
  suites green, zero script errors (3,225 PASS
  counted suite by suite); eyes map both
  orientations, Day 2 Move 16 at the
  Homestead, buttons whole. INDEX regenerated
  (372 files). LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Taken caches stand at road marched together
  without claimed ground 2026-12-31 (watchdog):
  empire-runs-itself audit. Taken caches stood
  at claimed ground together only when a claim
  stood, so a day 2 record naming five caches
  taken far north and no claim (mangled save)
  kept all five and a full purse on sixty move
  when the shortest tree through home and the
  caches runs seventy-eight. Every place stood
  on hangs off the road marched, claim or no
  claim, so the tree bound holds either way:
  one cache stands, the rest refill, the purse
  stands at zero; a day 7 record honestly
  holding the same caches stands as control.
  Stale pins restated: the steps and cachemove
  pins kept thirty by count day 1 and stood
  their sets day 2, but those roads never fit;
  day 1 keeps eleven and ten by tree, the sets
  stand day 5. Pin in test_empire, red before
  green (330 PASS, 1 FAIL to 331/0); render
  tool tools/cachealone_render.gd. 23 of 23
  suites green, zero script errors; eyes map
  both orientations, Day 2 Move 0 at the
  Homestead, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Move stands at explored ground together
  2026-12-31 (watchdog): empire-runs-itself
  audit. Move stood at claimed ground and taken
  caches together, but explored ground paid
  nothing, so a day 1 record naming ground
  thirty-four hexes east explored with a full
  thirty move (mangled save) saw thirty hexes
  of road and kept the whole purse. Fog lifts
  only around hexes stepped on and sight
  reaches four past the last step, so the
  farthest explored cell bounds the road from
  below by its distance from home less that
  sight, read off healed fog; the explored
  ground stands and the purse stands at what
  the march the days paid left past that reach,
  zero here. A day 2 record honestly holding
  the same ground and purse stands as control.
  Stale pin restated: the junk-save purse
  explores 20,100, eight hexes past sight, so
  it stands at twenty-two, not thirty. Pin in
  test_empire, red before green (331 PASS, 1
  FAIL to 332/0); render tool
  tools/fogmove_render.gd. 23 of 23 suites
  green, zero script errors (3,171 PASS counted
  suite by suite); eyes map both orientations,
  Day 1 Move 0 at the Homestead, buttons whole.
  INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal
  lock pending, not built unasked), then item 9
  endgame locks.
- Move stands at explored extremes together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Move stood at the farthest explored cell, but
  opposite extremes each paid that reach in full,
  so a day 2 record naming ground thirty-four
  hexes north and thirty-four south explored with
  a full thirty move (mangled save) saw both ends
  of the country and kept the whole purse. Each
  extreme was seen from a hex stepped on within
  sight, so the shortest tree through home and
  both extremes, less sight at each end, bounds
  the road marched from below; the axial extremes
  carry the bound, six cells however much fog
  stands, the explored ground stands, and a day 4
  record honestly holding the same ground and
  purse stands as control. Pin in test_empire, red
  before green (332 PASS, 1 FAIL to 333/0); render
  tool tools/fogends_render.gd. 23 of 23 suites
  green, zero script errors (3,228 PASS lines
  counted suite by suite); eyes map both
  orientations, Day 2 Move 0 at the Homestead,
  buttons whole. INDEX regenerated (375 files).
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Move stands at explored ground and taken
  caches together 2026-12-31 (watchdog):
  empire-runs-itself audit. Move stood at
  explored extremes together and at taken caches
  together, but each paid the same march in
  full, so a day 2 record naming ground thirty
  hexes north explored and a cache taken
  thirty-two hexes south with a full thirty move
  (mangled save) saw one end of the country,
  emptied the other, and kept nearly the whole
  purse on sixty move. The warband, claimed
  ground, and taken caches were stood on and
  each extreme was seen from within sight, so
  the shortest tree through home, all stood
  ground, and both extremes, less sight at each
  end, bounds the road marched from below; the
  explored ground and the cache stand, the purse
  stands at two, and a day 4 record honestly
  holding the same ground, cache, and purse
  stands as control. Pin in test_empire, red
  before green (333 PASS, 1 FAIL to 334/0);
  render tool tools/fogcache_render.gd. 23 of 23
  suites green, zero script errors; eyes map
  both orientations, Day 2 Move 2 at the
  Homestead, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Move stands at three explored extremes together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Move stood at explored extremes in pairs, but a
  third extreme paid nothing, so a day 3 record
  naming ground thirty hexes north, south, and
  east explored with a full thirty move (mangled
  save) saw three ends of the country and kept
  the whole purse on ninety move. Each extreme
  was seen from a hex stepped on within sight, so
  the shortest tree through stood ground and all
  three extremes, less sight at each end, bounds
  the road marched from below; the explored
  ground stands, the purse stands at twelve, and
  a day 4 record honestly holding the same ground
  and purse stands as control. Pin in test_empire,
  red before green (334 PASS, 1 FAIL to 335/0);
  render tool tools/fogtri_render.gd. 23 of 23
  suites green, zero script errors; eyes map both
  orientations, Day 3 Move 12 at the Homestead,
  buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Move stands at every explored extreme together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Extremes stood in pairs and triples, but a fourth
  extreme paid only what triples already charged,
  so a day 3 record naming ground thirty-one hexes
  north, thirty south, east, and northwest explored
  with a full thirty move (mangled save) saw four
  ends of the country and kept twelve on ninety
  move. The six axial extremes are the ends any
  road is judged by, so every subset of them now
  stands in one tree through stood ground, less
  sight at each end; no count of extremes pays
  less than the tree that saw them all. The
  explored ground stands, the purse stands at
  seven, and a day 4 record honestly holding the
  same ground and purse stands as control. Pin in
  test_empire, red before green (335 PASS, 1 FAIL
  to 336/0); render tool tools/fogquad_render.gd.
  23 of 23 suites green, zero script errors (3,175
  PASS counted suite by suite); eyes map both
  orientations, Day 3 Move 7 at the Homestead,
  buttons whole. INDEX regenerated (378 files).
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Cleared dens stand at road marched together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Claimed ground, taken caches, and explored ground
  stood at the road marched, but a won den paid
  nothing, so a day 1 record naming Thorn, Bog, and
  Night dens won with a full thirty move (mangled
  save) emptied ground a hundred forty-two hexes
  east and kept the whole purse. A den is won
  standing on its hex, so the shortest tree through
  home, the warband, claimed ground, and won dens
  bounds the road from below: dens stand nearest
  first while the tree fits the march the days
  paid, a den past the road refills, won dens join
  stood ground for the cache and fog trees, and the
  purse stands at thirteen. A day 7 record honestly
  holding the same dens and purse stands as
  control. Pin in test_empire, red before green
  (336 PASS, 1 FAIL to 337/0); render tool
  tools/denroad_render.gd. 23 of 23 suites green,
  zero script errors (3,232 PASS counted suite by
  suite); eyes map both orientations, Day 1 Move 13
  at the Homestead, buttons whole. INDEX
  regenerated (379 files). LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock pending,
  not built unasked), then item 9 endgame locks.
- Ascension wins stand at road marched together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Wins stood past the Spire gate and dens stood at
  the road marched, but a win paid no road, so a
  day 9 record naming both strongholds claimed and
  two wins with a full thirty move (mangled save)
  held wins from a Spire no march reached: the tree
  through home and both holds runs 262 of the 270
  the days paid, through the Spire 298. A win is won
  standing on the Spire hex, so the shortest tree
  through home, the warband, stood ground, and the
  Spire bounds the road from below: past it the wins
  leave and the holds stand, inside it the Spire
  joins stood ground for the cache and fog trees and
  the purse stands at what the march left past the
  tree, two on day 10. One standing pays every win,
  the Spire refights from its own hex. Stale pin
  restated: the round trip's warband at 4,4 makes
  the tree 394, so it earns its march day 14, not
  day 12, assertions unchanged. Pin in test_empire,
  red before green (337 PASS, 1 FAIL to 338/0);
  render tool tools/spireroad_render.gd. 23 of 23
  suites green, zero script errors; eyes map both
  orientations, Day 9 Move 8 at the Artillery
  Stronghold, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Pantry meals stand at meals eaten together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry meals stood at bakes lived in full, but a
  day 4 record naming forty-eight bread beside a
  full-bond creature, a retired pair, and two bread
  queued (mangled save) held sixty bakes of the
  forty-eight the one oven paid. Every bond point
  ate a favorite meal, retired parents ate theirs
  before retiring, every fusion ate its meal, and
  queued meals are bakes already spent, so held
  meals stand at what is left, first meals
  standing; creatures and queue stand, a day 5
  record honestly holding the same bread stands as
  control. Stale pin restated: the turnips-cooked
  day 1 record held twelve meals beside two queued,
  fourteen bakes of twelve paid, so its elixir now
  stands at two, turnip bound unchanged. Pin in
  test_empire, red before green (338 PASS, 1 FAIL
  to 339/0); render tool tools/mealeaten_render.gd.
  23 of 23 suites green, zero script errors (3,178
  PASS counted suite by suite); eyes farm both
  orientations, Day 4 Bread 36 Meals 36, buttons
  whole. INDEX regenerated. LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next
  in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Pantry eggs stand at eggs eaten together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry meals stood at meals eaten together, but
  pantry eggs stood at eggs cooked into held and
  queued meals only, so a day 4 record naming
  forty-eight eggs beside a full-bond Gale, a
  retired Gale, and a retired Mire (mangled save)
  held the eggs their bond meals ate twice. Every
  bond point ate the bloodline's favorite and only
  a favorite builds bond, so Gale bond ate omelets
  and Mire bond ate elixirs, read off the recipes;
  the creatures stand and the pantry stands at
  thirty-three of the forty-eight laid. A day 6
  record honestly holding the same eggs stands as
  control. Pin in test_empire, red before green
  (339 PASS, 1 FAIL to 340/0); render tool
  tools/eggeaten_render.gd. 23 of 23 suites green,
  zero script errors (3,235 PASS counted suite by
  suite); eyes farm both orientations, Day 4,
  buttons whole. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Pantry turnips stand at turnips eaten together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry eggs stood at eggs eaten together, but
  pantry turnips stood at turnips cooked into held
  and queued meals only, so a day 4 record naming
  128 turnips beside a full-bond Briar, a retired
  Briar, and a retired Mire (mangled save) held
  the turnips their bond meals ate twice. Every
  bond point ate the bloodline's favorite and only
  a favorite builds bond, so Briar bond ate stews
  and Mire bond ate elixirs, read off the recipes;
  the creatures stand and the pantry stands at
  113 of the 128 harvested. A day 5 record honestly
  holding the same turnips stands as control. Pin
  in test_empire, red before green (340 PASS, 1
  FAIL to 341/0); render tool
  tools/turnipeaten_render.gd. 23 of 23 suites
  green, zero script errors (3,236 PASS counted
  suite by suite); eyes farm both orientations,
  Day 4, buttons whole. INDEX regenerated (383
  files). LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Pantry flour stands at flour eaten together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry turnips stood at turnips eaten together,
  but pantry flour stood at flour baked into held
  and queued bread only, so a day 4 record naming
  96 flour beside a full-bond Shell, a retired
  Shell, and a retired Shell (mangled save) held
  the flour their bond bread ate twice. Every bond
  point ate the bloodline's favorite and only a
  favorite builds bond, so Shell bond ate bread,
  read off the recipes; the creatures stand and
  the pantry stands at 87 of the 96 the mill
  ground. A day 5 record honestly holding the
  same flour stands as control. Pin in test_empire,
  red before green (341 PASS, 1 FAIL to 342/0);
  render tool tools/floureaten_render.gd. 23 of 23
  suites green, zero script errors (3,237 PASS
  counted suite by suite); eyes farm both
  orientations, Day 4, buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Pantry ember peppers stand at peppers eaten
  together 2026-12-31 (watchdog): empire-runs-itself
  audit. Pantry flour stood at flour eaten together,
  but pantry peppers stood at peppers cooked into
  held and queued skewers only, so a day 4 record
  naming 64 peppers beside a full-bond Kiln, a
  retired Kiln, and a retired Kiln (mangled save)
  held the peppers their bond skewers ate twice.
  Every bond point ate the bloodline's favorite and
  only a favorite builds bond, so Kiln bond ate
  skewers, read off the recipes; the creatures stand
  and the pantry stands at 55 of the 64 harvested.
  A day 5 record honestly holding the same peppers
  stands as control. Pin in test_empire, red before
  green (342 PASS, 1 FAIL to 343/0); render tool
  tools/peppereaten_render.gd. 23 of 23 suites green,
  zero script errors (3,182 PASS counted suite by
  suite); eyes farm both orientations, Day 4,
  buttons whole. INDEX regenerated. LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Pantry raw meat stands at meat eaten together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry peppers stood at peppers eaten together,
  but pantry meat stood at meat cooked into held
  and queued meals only, so a day 4 record naming
  584 raw meat beside a full-bond Fang, a retired
  Fang, and a retired Kiln (mangled save) held
  the meat their bond meals ate twice. Every bond
  point ate the bloodline's favorite and only a
  favorite builds bond, so Fang bond ate roast
  meat and Kiln bond ate skewers, read off the
  recipes; the creatures stand and the pantry
  stands at 575 of the 584 kills and hunts paid.
  A day 5 record honestly holding the same meat
  stands as control. Pin in test_empire, red
  before green (343 PASS, 1 FAIL to 344/0);
  render tool tools/meateaten_render.gd. 23 of 23
  suites green, zero script errors (3,239 PASS
  counted suite by suite); eyes farm both
  orientations, Day 4, buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Pantry wheat stands at wheat eaten together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry meat stood at meat eaten together and
  pantry flour at flour eaten together, but pantry
  wheat stood at wheat milled into held flour,
  held and queued bread, and queued milling only,
  so a day 4 record naming 128 wheat beside a
  full-bond Shell, a retired Shell, and a retired
  Shell (mangled save) held the wheat their bond
  bread ate twice. Every bond point ate the
  bloodline's favorite and only a favorite builds
  bond, so Shell bond ate bread, its flour milled
  from wheat, read off the recipes; the creatures
  stand and the pantry stands at 119 of the 128
  harvested. A day 5 record honestly holding the
  same wheat stands as control. Pin in test_empire,
  red before green (344 PASS, 1 FAIL to 345/0);
  render tool tools/wheateaten_render.gd. 23 of 23
  suites green, zero script errors (3,240 PASS
  counted suite by suite); eyes farm both
  orientations, Day 4, buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Pantry stands at fusion meal eaten together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry ingredients stood at bond meals eaten
  together, but every fusion also ate a parent's
  favorite meal, so a day 4 record naming
  forty-eight eggs beside a full-bond Gale and a
  retired Gale pair (mangled save) held the
  omelet eggs twice. Same tier, the meal was
  either parent's favorite, so each ingredient
  stands at the least either could have eaten; a
  graft ate the higher tier parent's favorite
  exactly, read off the recipes. The creatures
  stand and the pantry stands at twenty-eight of
  the forty-eight laid; a day 6 record honestly
  holding the same eggs stands as control. Stale
  pins restated: the six eaten pins each held
  their fusion meal's least ingredient twice, so
  eggs, turnips, flour, peppers, meat, and wheat
  each stand one lower, assertions otherwise
  unchanged. Pin in test_empire, red before green
  (345 PASS, 1 FAIL to 346/0); render tool
  tools/fusioneaten_render.gd. 23 of 23 suites
  green, zero script errors (3,185 PASS counted
  suite by suite); eyes farm both orientations,
  Day 4, buttons whole. INDEX regenerated.
  LANDED-HEADLESS, main front pipes, phone verdict
  closes item 8. Next in item 8: patrol earn lock
  (Micheal lock pending, not built unasked), then
  item 9 endgame locks.
- Pantry flour stands at flour queued together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry meals stood at meals eaten together with
  the oven queue counted, but pantry flour stood
  at flour baked and eaten only, so a day 2 record
  naming forty-eight flour beside twenty-four
  flour queued at the mill (mangled save) held
  seventy-two flour the one mill ground at most
  forty-eight of. The queue stands and the pantry
  stands at twenty-four of the forty-eight ground;
  a day 3 record honestly holding the same flour
  and queue stands as control. Stale pin restated:
  the wheat-milled day 1 record held twelve flour
  beside four queued and twelve baked, twenty-eight
  grinds of the twenty-four paid, so its flour now
  stands at eight, wheat bound unchanged. Pin in
  test_empire, red before green (346 PASS, 1 FAIL
  to 347/0); render tool tools/flourqueued_render.gd.
  23 of 23 suites green, zero script errors; eyes
  farm both orientations, Day 2, buttons whole.
  INDEX regenerated (389 files). LANDED-HEADLESS,
  main front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Pantry wheat stands at flour queued together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry flour stood at flour queued together, but
  pantry wheat was cut against the flour named
  before the eaten and queued heals, so a day 2
  record naming sixteen wheat beside forty-eight
  flour and twenty-four flour queued at the mill
  (mangled save) lost its wheat to flour the heal
  itself removed. Wheat stands last, off the flour
  that stands: held, baked, and queued flour plus
  eaten flour is the wheat already spent, read off
  the recipes; the sixteen wheat honestly stands,
  a day 3 record holding the same stands as
  control. Stale pin restated: the wheat-milled
  day 1 record's flour stands at eight after the
  queued heal, so its wheat stands at eight, not
  four charged twice. Pin in test_empire, red
  before green (347 PASS, 1 FAIL to 348/0);
  render tool tools/wheatqueued_render.gd. 23 of
  23 suites green, zero script errors (3,187 PASS
  counted suite by suite); eyes farm both
  orientations, Day 2, buttons whole. INDEX
  regenerated. LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Pantry flour stands at meals eaten together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry wheat stood at flour that stands, but
  pantry flour was cut against bread named before
  the meals eaten heal, so a day 4 record naming
  fifty-five flour beside forty-eight bread, a
  full-bond Kiln, a retired Briar and Shell pair,
  and two bread queued (mangled save) lost its
  flour to twelve bread the heal itself removed.
  Baked flour stands last, off the bread that
  stands, and the flour heals read the flour
  named before the baked cut; the bread stands at
  thirty-six and the flour honestly stands at
  fifty-five, a day 5 record holding the same as
  control. Pin in test_empire, red before green
  (348 PASS, 1 FAIL to 349/0); render tool
  tools/flourmeal_render.gd. 23 of 23 suites
  green, zero script errors (3,188 PASS counted
  suite by suite); eyes farm both orientations,
  Day 4, Bread 36, buttons whole. INDEX
  regenerated (391 files). LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8.
  Next in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Pantry eggs stand at meals eaten together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry flour stood at meals eaten together, but
  pantry eggs were cut against elixirs named before
  the meals eaten heal, so a day 4 record naming ten
  eggs beside forty-eight elixirs, a full-bond Kiln,
  a retired Briar and Shell pair, and two elixirs
  queued (mangled save) lost its eggs to twelve
  elixirs the heal itself removed. Cooked eggs stand
  last, off the meals that stand, and the egg heal
  reads the eggs named before the cooked cut; the
  elixirs stand at thirty-six and the ten eggs
  honestly stand, a day 5 record holding the same
  as control. Pin in test_empire, red before green
  (349 PASS, 1 FAIL to 350/0); render tool
  tools/eggmeal_render.gd. 23 of 23 suites green,
  zero script errors (3,189 PASS counted suite by
  suite); eyes farm both orientations, Day 4,
  Meals 36, buttons whole. INDEX regenerated (392
  files). LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Pantry turnips stand at meals eaten together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry eggs stood at meals eaten together, but
  pantry turnips were cut against elixirs named
  before the meals eaten heal, so a day 4 record
  naming eighty-four turnips beside forty-eight
  elixirs, a full-bond Kiln, a retired Briar and
  Shell pair, and two elixirs queued (mangled
  save) lost its turnips to twelve elixirs the
  heal itself removed. Cooked turnips stand last,
  off the meals that stand, and the turnip heal
  reads the turnips named before the cooked cut;
  the elixirs stand at thirty-six and the
  eighty-four turnips honestly stand, a day 5
  record holding the same as control. Stale pin
  restated: the turnips-cooked day 1 record's
  turnips stand at ten, not eight charged against
  removed elixirs. Pin in test_empire, red before
  green (350 PASS, 1 FAIL to 351/0); render tool
  tools/turnipmeal_render.gd. 23 of 23 suites
  green, zero script errors (3,190 PASS counted
  suite by suite); eyes farm both orientations,
  Day 4, Meals 36, buttons whole. INDEX
  regenerated (393 files). LANDED-HEADLESS, main
  front pipes, phone verdict closes item 8. Next
  in item 8: patrol earn lock (Micheal lock
  pending, not built unasked), then item 9
  endgame locks.
- Pantry ember peppers stand at meals eaten
  together 2026-12-31 (watchdog): empire-runs-itself
  audit. Pantry turnips stood at meals eaten
  together, but pantry peppers were cut against
  skewers named before the meals eaten heal, so a
  day 4 record naming twenty-three peppers beside
  forty-eight skewers, a full-bond Kiln, a retired
  Briar and Shell pair, and two skewers queued
  (mangled save) lost its peppers to twelve
  skewers the heal itself removed. Cooked peppers
  stand last, off the meals that stand, and the
  pepper heal reads the peppers named before the
  cooked cut; the skewers stand at thirty-six and
  the twenty-three peppers honestly stand, a day 5
  record holding the same as control. Pin in
  test_empire, red before green (351 PASS, 1 FAIL
  to 352/0); render tool tools/peppermeal_render.gd.
  23 of 23 suites green, zero script errors (3,247
  PASS counted suite by suite); eyes farm both
  orientations, Day 4, Meals 36, buttons whole.
  INDEX regenerated. LANDED-HEADLESS, main front
  pipes, phone verdict closes item 8. Next in
  item 8: patrol earn lock (Micheal lock pending,
  not built unasked), then item 9 endgame locks.
- Pantry raw meat stands at meals eaten together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry peppers stood at meals eaten together,
  but pantry meat was cut against skewers named
  before the meals eaten heal, so a day 4 record
  naming 543 raw meat beside forty-eight skewers,
  a full-bond Kiln, a retired Briar and Shell
  pair, and two skewers queued (mangled save)
  lost its meat to twelve skewers the heal itself
  removed. Cooked meat stands last, off the meals
  that stand, and the meat heal reads the meat
  named before the cooked cut; the skewers stand
  at thirty-six and the 543 meat honestly stands,
  a day 5 record holding the same as control. Pin
  in test_empire, red before green (352 PASS, 1
  FAIL to 353/0); render tool
  tools/meatmeal_render.gd. 23 of 23 suites green,
  zero script errors (3,248 PASS counted suite by
  suite); eyes farm both orientations, Day 4,
  Meals 36, buttons whole. INDEX regenerated (395
  files). LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Oven queue stands at meals eaten together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry meals and every ingredient stood at meals
  eaten together, but the oven queue stood at
  bakes lived in full, so a day 4 record naming
  forty-eight skewers queued beside a full-bond
  Kiln and a retired Briar and Shell pair (mangled
  save) claimed fifty-eight bakes of the
  forty-eight the one oven paid. Ten meals eaten
  stand, the queue stands at thirty-eight, head
  standing, held meals at what is left after it;
  a day 5 record holding the same queue stands as
  control. Pin in test_empire, red before green
  (353 PASS, 1 FAIL to 354/0); render tool
  tools/queueeaten_render.gd. 23 of 23 suites
  green, zero script errors (3,249 PASS counted
  suite by suite); eyes farm both orientations,
  Day 4, buttons whole. INDEX regenerated (396
  files). LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Mill queue stands at flour eaten together
  2026-12-31 (watchdog): empire-runs-itself audit.
  The oven queue stood at meals eaten together,
  but the mill queue stood at grinds lived in
  full, so a day 4 record naming ninety-six flour
  queued beside a full-bond Shell and a retired
  Shell pair (mangled save) claimed a hundred and
  six grinds of the ninety-six the one mill paid.
  Ten flour eaten stand, the queue stands at
  eighty-six, head standing, held flour at what
  is left after it; a day 5 record holding the
  same queue stands as control. Stale pin
  restated: the kitchen queue day 1 record's
  twelve queued bread already claim twelve
  grinds, so its mill queue stands at twelve,
  not twenty-four. Pin in test_empire, red before
  green (354 PASS, 1 FAIL to 355/0); render tool
  tools/millqueue_render.gd. 23 of 23 suites
  green, zero script errors (3,250 PASS counted
  suite by suite); eyes farm both orientations,
  Day 4, buttons whole. INDEX regenerated (397
  files). LANDED-HEADLESS, main front pipes,
  phone verdict closes item 8. Next in item 8:
  patrol earn lock (Micheal lock pending, not
  built unasked), then item 9 endgame locks.
- Pantry seeds stand at cleared ground together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Pantry seeds stood at seeds sown together, but
  the sown count read the field before the
  cleared-plot heal, so a day 1 record naming
  twenty-eight wheat seed beside sixteen wheat
  growing on sixteen unlocked plots (mangled
  save) lost its seed to nine crops the heal
  itself reset bare. Seeds stand last, off the
  field that stands: the starter four and three
  cleared plots the wood paid for keep their
  wheat, seven sown in all, and the pantry
  stands at twenty-one; a day 4 record naming
  eighty-eight seed beside the same field stands
  at seventy-two as control. Pin in test_empire,
  red before green (355 PASS, 1 FAIL to 356/0);
  render tool tools/seedcleared_render.gd. 23 of
  23 suites green, zero script errors (3,251 PASS
  counted suite by suite); eyes farm, Day 1,
  Seed 21, buttons whole. INDEX regenerated (398
  files). LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Retired parents stand at tier lived together
  2026-12-31 (watchdog): empire-runs-itself audit.
  Roster tier stood at nights lived, but a retired
  parent's tier loaded as named, so a day 4 record
  naming a tier 99 Gale parent beside a tier 2 Mire
  parent (mangled save) charged the fusion meal as
  a graft at the Gale's omelet exactly and kept a
  second bloodline no tier 1 parent ever wore. A
  parent bonded full at its tier before retiring,
  so its tier lands a generation behind the
  roster's: tier 1 parents retire day 4, tier 2
  day 7, tier 4 day 13. Both parents stand tier 1,
  seconds shed, fusion meal at the least either
  favorite ate, eggs at thirty-two; a day 13
  record naming the same parents stands at the
  tier 4 cap, eggs untouched as control. Pin in
  test_empire, red before green (356 PASS, 1 FAIL
  to 357/0); render tool
  tools/parenttier_render.gd. 23 of 23 suites
  green, zero script errors (3,252 PASS counted
  suite by suite); eyes farm both orientations,
  Day 4, buttons whole. INDEX regenerated (399
  files). LANDED-HEADLESS, main front pipes, phone
  verdict closes item 8. Next in item 8: patrol
  earn lock (Micheal lock pending, not built
  unasked), then item 9 endgame locks.
- Strongholds, Warlord squads distinct synergy,
  Spire gate both strongholds.
- Patrol auto-farm ceiling then ration: march, fight
  unwatched, report resources/kills/captures, stop
  rules KO/nets/food. Earn point Micheal lock.
- Empire runs itself while campaigning: pantry full
  on return is the test.

## 9. Endgame (Stage 4)

- Astral Spire gauntlet, Endless Ascension,
  Pristine Catalysts and Heirloom Cores break limits.
- Endgame teeth Micheal lock: adaptive Warlords,
  territory defense, forbidden mechanics, mutators.
  Real gameplay, not vanity.
- Credits, Dev News updates, privacy hosted before
  any service wires. Release signing, AAB, listing
  claims only shipped truth.

## Standing, every slice

- Toolbox first: catalog, repo index, existing addon
  before new code. Shared addons tweaked per game.
- Art single channel, failure log alignment, main
  sole pusher. Drift check staging against HEAD
  before landing, every time.
- Phone verdict closes. Nothing visual or audio
  closes headless alone.
