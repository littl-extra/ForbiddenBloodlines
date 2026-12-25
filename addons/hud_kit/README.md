# HUD Kit

Generic heads-up display pieces: bars, resource chips, timer,
objective tracker, toast queue, banner. Data in, signals out,
zero dependencies. Dark glass style.

## Install (one line)

Copy this folder into `addons/`, then:

```gdscript
var hud := HudKit.install(self)
```

## Use

```gdscript
hud.set_bar({"id": "hp", "label": "Health", "value": 72, "max": 100,
    "color": Color(0.85, 0.25, 0.25), "shield": 15, "overheal": 0})
hud.set_bar("xp", 40, 100)                 # shorthand form
hud.set_chip("coins", 250, {"label": "Coins"})
hud.set_timer(95, {"running": true})       # shows 01:35
hud.set_objectives(["Reach the gate",
    {"text": "Find the key", "done": true, "progress": "1/1"}])
hud.toast("Saved")
hud.banner("Wave 2", "Hold the line")
hud.toast_shown.connect(func(text): print(text))
hud.banner_done.connect(func(text): print("done ", text))
```

API: `set_bar` (dict or id/value/max), `get_bar`, `bar_fraction`,
`remove_bar`, `clear_bars`; `set_chip`, `get_chip`, `chip_text`,
`remove_chip`, `clear_chips`; `set_timer(seconds, opts)`,
`timer_text()` (mm:ss), `start_timer`, `pause_timer`,
`timer_finished` signal; `set_objectives`, `add_objective`,
`complete_objective(index_or_text)`, `get_objectives`;
`toast(text, duration)`, `dismiss_toast`; `banner(text,
subtitle, duration)`, `dismiss_banner`. Install opts: `bars`,
`chips`, `objectives`, `timer`, `full_rect`.

Values clamp and malformed input coerces: NaN/inf become 0,
`max <= 0` becomes 1, value/shield/overheal clamp into range.
Time-driven parts advance in `_process`, and via `tick(delta)`
for manual or deterministic driving.

## Tests

`tests/test_toolkit_panels.gd` covers this addon with the other
toolkit panels.
