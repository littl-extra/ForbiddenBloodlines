# fat_slider

Fat-finger slider: thumb-sized grabber (44px disc, 52px
highlighted), thick track, 56px minimum height on every slider
it touches. Engine default grabber is a fingernail target.

- `FatSliderToolkit.apply(slider)` styles in place and returns
  the slider; height is a parameter, never shrinks a taller row.
- Colors, grabber size, corner and track margin via `opts`;
  defaults reuse cached grabber textures.
- Grabber discs generated in code, no textures to ship.
  Zero dependencies.

Install: copy the folder, one preload line per caller.
Wired in the clean screens: pause aggression,
settings rows, the ui_kit slider factory, and the
gamepad deadzone slider all apply it, so no player
slider ships with the engine fingernail grabber.
Tested by `tests/test_fat_slider.gd`.
