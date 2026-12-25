# FX

One-shot juice. Everything frees itself; the game just calls and
forgets. `fx.gd` is static functions on a preloaded script, not an
autoload or a `class_name`:

```gdscript
const FX := preload("res://addons/fx/fx.gd")
const Hitstop := preload("res://addons/fx/hitstop.gd")
```

- `FX.damage_number(parent, at, text, color)` floats a Label3D up
  and fades it out. `FX.burst(parent, at, color, count)` fires a
  one-shot GPUParticles3D puff. `FX.splat(parent, at, color,
  radius)` leaves a flat ground mark that fades. All take a parent
  node and a world position; color and count/radius have defaults.
- Local copy notes (2026-12-25): the hero-specific fan, slash,
  wand and roundhouse shapes stayed in the toolbox. `splat`
  rides the height it is given so marks sit on raised hex tops.
  Burst cleanup is a tween bound to the burst, so a scene exit
  mid-burst cannot call into a freed node. `hitstop` guards
  freeze(0) and restores time_scale on leaving the tree.
- `hitstop.gd` is an instance, not a static: preload it, add one
  node, call `freeze(frames)` on it. It drops `Engine.time_scale`
  to 0.05 for that many physics frames, then restores it to 1.0.
  Frame-counted, so it is exact and testable, not timer-based. A
  second `freeze()` while one is running is ignored. Call it on a
  kill or a big hit; the gym freezes 2 frames when a foe dies.
