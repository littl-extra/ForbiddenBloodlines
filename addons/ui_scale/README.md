# ui_scale

Leaf addon, zero dependencies. One rule: portrait UI is 1x,
landscape is 2x (`UiScale.factor(viewport_size)`).
Touch layout scale lives here too:
`UiScale.layout_factor(viewport_size)` is authored
for a 720p short side and clamped 0.55 to 1.6, so
tiny and huge viewports stay usable.

Copy this folder alone into any project. Other addons preload
`res://addons/ui_scale/ui_scale.gd` directly; the old
`addons/ui/ui_scale.gd` is a compatibility shim extending this file.

Junk sizes read as portrait, never landscape or NAN: a NAN, INF, zero, or negative dimension is not a screen. Junk `layout_factor` tuning falls back to the shipped base/clamps, an inverted clamp pair reads low..high, and an INF size clamps to hi.
