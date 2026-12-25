# Haptics

One node, one call. It is not an autoload or a `class_name`:
preload `addons/haptics/haptics.gd`, instantiate it, add it to the
tree, and call `pulse(ms)` on the instance (default 50 ms). It
wraps `Input.vibrate_handheld`, a no-op where the device has no
vibrator, so call it anywhere, including headless tests.

The gym wires one instance: hero hurt is a 60 ms buzz, a foe going
down to the hero's credit is 40 ms, a level-up is 80 ms. A new feel
is a new call site, not a new system.

Junk cannot buzz or burn the throttle: NAN/INF/zero/negative strength is inert and does not count as played, `pulse(ms)` clamps to 0..1000, and pattern names normalize case/whitespace.
