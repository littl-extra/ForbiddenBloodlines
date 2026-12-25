# Indigo Dawn: the palette direction

One direction for every scene, so the game reads as one
painted place instead of six lit rooms. The plates, title
logo, and card frame already speak it: indigo night, dawn
gold on the horizon, cream light. Scene light, ground, and
UI answer in the same language. Bloodline heraldry is
identity and does not move; it pops because the stage
under it finally agrees with itself.

Declutter rule first: color is not decoration budget.
Fewer hues, each with one job. If a new color cannot name
its job from the table below, it does not land.

## Named swatches

| Swatch | Hex | Job |
| --- | --- | --- |
| Deep Indigo | #161630 | Panel and bar ground, night stage, text shadow base |
| Indigo Stone | #23234D | Button ground, raised panel, lab slab |
| Indigo Raised | #313169 | Hover and raised surface only |
| Dawn Violet | #6B65AB | Ambient shadow family, fog kin |
| Sun Gold | #FFD9A0 | The one sun, every scene, warm key light |
| Gold | #C79E4D | Borders, rules, quiet emphasis |
| Bright Gold | #F2C75C | Objective, hover border, pressed answer, kit accent |
| Cream | #FFF5D6 | Primary text on indigo |
| Muted Cream | #D8CAA7 | Secondary text, disabled-adjacent labels |
| Dawn Rose | #E88B78 | Sparing warm accent: warnings, dawn beats |
| Meadow | #375F33 | Ground apron and grass cap family |
| Meadow Deep | #2A4F2E | Ground shadow side, checker partner |
| Cliff Earth | #6B543A | Cliff and dirt family |
| Fog Indigo | #4D568C | Fog of war and mist, alpha carried in code |

Bloodline accents stay exactly as creature_body.gd owns
them (Kiln ember, Briar leaf, Shell sand, Fang orchid,
Gale sky, Mire bog, plus lit and rim families). They are
heraldry worn on the stage, never stage paint. No UI
element borrows a bloodline hue except where the creature
itself is the subject (card frame tint, stat bars).

## Usage ratios

Per screen, roughly: 60 percent indigo and dawn sky
(plates, ambient, panels), 25 percent terrain family
(meadow, cliff, stone), 10 percent cream and gold UI,
5 percent bloodline heraldry and emissive. Gold is a
border and a signal, never a fill, except the pressed
button answer. Emissive stays rationed per ART.md.

## Light, one language

- One warm sun (Sun Gold) in every scene. No white sun.
- Indigo ambient everywhere; shadows go violet, never
  grey. Grey-blue ambient is retired.
- Day scenes (map, fight, farm) lift ambient energy;
  fight highest so both squads read at phone size.
- Night scenes (title, lab, roster) deepen ambient and
  let plates, ring, and card carry the warmth.
- Background color is the plate fallback and stays in
  the indigo family per scene, never sky blue.

Per-scene rows live in src/palette.gd SCENE_LIGHT and are
pinned by tests/test_palette.gd. Change the row there,
never a scene literal.

## Ground and apron

Ground planes answer the plates: Meadow family with a
violet-leaning shadow side, Cliff Earth on verticals,
Indigo Stone on built stages (lab slab, title terrace
kin). Hard stage edges soften by value agreement with
the plate horizon, not by new geometry in this slice.
Fog of war is Fog Indigo; unexplored stays the darkest
read on the map.

## UI

- Panels and bars: Deep Indigo at scene alpha, Gold
  border, one builder (Palette.panel_style). Alpha is
  the only per-panel choice.
- Buttons: Indigo Stone, Gold border, Cream text,
  Indigo Raised hover with Bright Gold border, pressed
  answers gold, disabled is dim stone. One scheme,
  src/button_style.gd, swatches from palette.gd.
- UiKit tokens come from Palette.kit_config(). The kit
  dark preset teal accent is retired by token override;
  accent is Bright Gold, accent text Deep Indigo.
  Sliders, toggles, and kit panels inherit the same
  table, so settings stops being a second UI language.
- No teal anywhere in chrome. Teal survives only as
  terrain and creature color where it means water,
  bog, or Gale.

## Text contrast rules

Measured WCAG ratios, pinned in the palette suite:

- Cream on Deep Indigo 16.2, on Indigo Stone 13.6.
  Primary text, always legal.
- Muted Cream on Deep Indigo 10.9. Secondary text.
- Bright Gold on Deep Indigo 11.0. Objective and
  emphasis text; Deep Indigo on Bright Gold 11.0 for
  accent fills.
- Gold on Deep Indigo 7.1. Borders and large labels
  only, never body text.
- Text over plates or terrain carries the indigo text
  shadow; bare white over bright sky is retired.
- Floor for any new text pair: 4.5 body, 3.0 large.
  The suite computes it; argue with the number, not
  the screenshot.

## What this slice does not do

No layout moves, no text changes, no creature recolor,
no plate regeneration. Stage edge geometry, HUD density,
and plot dressing are separate slices. Palette makes
the existing screens agree; declutter of elements is
Micheal's page-by-page call, one screen at a time.
