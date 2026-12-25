# Pause toolkit

Generic pause/settings wiring, caller-applies. Owns the
origin a subpanel was opened from (Back/Close returns there,
never the wrong menu), shapes the pause button list, and
hosts a caller-supplied settings surface. Zero dependencies;
the game owns panels and scene changes.

## Install (one line)

Copy this folder into `addons/`, then:

```gdscript
var pause := PauseToolkit.new()
```

## Use

```gdscript
var entries := pause.pause_entries(
    {"resume": resume, "map": open_map,
     "settings": open_settings,
     "main_menu": to_menu, "exit": quit},
    [{"label": "Map", "key": "map"},
     {"label": "Settings", "key": "settings"}])
# entries: [label, Callable] pairs, Resume first, subpanels
# wrapped with origin "pause", exits clearing origin.

pause.build_settings_ui(layer, my_settings_control,
    settings_res, on_applied, on_closed, on_controls, rows)
pause.open_settings(settings_res)  # load, bind, open
var back_to := pause.take_origin()  # where Close returns
```

The settings control is duck-typed: `bind(res)`, `open()`,
and `add_extra_row(row)` are called only when the control
has those methods, and `applied` / `closed` /
`controls_requested` are connected only when it has those
signals. A bare `Control` is a legal settings surface; it is
shown as-is. The hosted control runs
`PROCESS_MODE_ALWAYS` and its panel gets a dark style, so it
stays live and readable over a paused world.

Forced-choice panels (a choice the game is waiting on)
must never be replaced by a user toggle, or the choice
and its continuation are lost:
`PauseToolkit.can_user_replace(current_id,
current_visible, next_id, forced)` gates user entry
against the caller's forced panel id list; ordinary
panels switch freely, internal flow still advances
forced to forced through the game's own open calls.
`PauseToolkit.freeze(node)` makes a spawned subtree
`PROCESS_MODE_PAUSABLE` recursively, so projectiles
parented to an always-live host stop behind panels;
it returns the node, and null in is null out.

API: `open_from(from, action)`, `take_origin()`,
`clear_origin()`, `settings_open()`,
`PauseToolkit.any_open(controls)`,
`PauseToolkit.is_forced(panel_id, forced)`,
`PauseToolkit.can_user_replace(current_id,
current_visible, next_id, forced)`,
`PauseToolkit.freeze(node)`,
`build_settings_ui(layer, control, res, on_applied,
on_closed, on_controls, extra_rows)`, `open_settings(res)`,
`label_button(name, text, on_press)`,
`pause_entries(actions, subpanels, exits)`. Exits default
to Main Menu / Exit to Home; rows whose action is missing
are skipped, so a game wires only the panels it has.

## Tests

`tests/test_toolkit_core.gd` covers this addon with the
other core toolkits.

Junk is inert, never a script error: origin and panel
ids normalize, wrong-arity actions and duck-typed seams
(bind/open/load/add_extra_row/label/entry) are skipped,
freed/junk panels read closed, rebuilding settings never
double-connects `controls_requested`, blank button names
read shipped, junk label returns keep the old label
(numbers stringify), and junk entry labels/keys skip.
