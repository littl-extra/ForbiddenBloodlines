# title_border

Overlay frame for a title/first screen: gold vine
work, green leaves, purple gems by default. Pure
draw, no input, scales to any aspect.

- Add `TitleBorderToolkit` full-rect over the art;
  keep layout inside `inset` (default 28).
- Recolor via the palette vars (`gold`, `leaf`,
  `gem` and their dark/light partners) to match
  your own logo; defaults are the shipped look.
- Corner flourishes, alternating leaves, tendril
  curls and gem studs are all procedural; tiny
  rects draw nothing instead of smearing.

Install: copy the folder, one preload line.
Tested by `tests/test_title_border.gd`.
