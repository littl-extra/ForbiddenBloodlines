# fat_scrollbar

Fat-finger scrollbar: 48px wide bar, bright grabber, dark
track, pressed state distinct, on every settings scroll it
touches. Engine default is a thin fingernail target.

- `FatScrollbarToolkit.apply(scroll)` styles in place and
  returns the bar; width is a parameter, colors/corner/
  margin via `opts`.
- `FatScrollbarToolkit.wrap(scroll, content)` adds the fat
  bar always-shown plus a reserved 56px gutter, so rows
  never run under the bar or reflow mid-tap.
- Styleboxes generated in code, no textures to ship.
  Zero dependencies.

Install: copy the folder, one preload line per caller.
Wired in the clean screens: settings, keyboard bindings,
gamepad remap, bag, crafting, skills, shop, pause, and
the ui_kit scroll factory (themed, token width)
all apply it (reserving its width where the panel sets a
box width), so no player panel scroll ships thin.
Tested by `tests/test_fat_scrollbar.gd`.
