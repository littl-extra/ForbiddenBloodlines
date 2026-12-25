class_name PauseToolkit
extends RefCounted
## Pause toolkit: generic pause/settings wiring, caller-applies.
## Owns the origin a subpanel was opened from (Back/Close
## returns there, never the wrong menu), shapes the pause
## button list, and hosts a caller-supplied settings surface.
## The game owns panels and scene changes; this owns the
## pause contract. Zero dependencies.
##
##   var pause := PauseToolkit.new()
##   var entries := pause.pause_entries(actions, subpanels)
##   pause.build_settings_ui(layer, my_settings_control,
##       settings_res, on_applied, on_closed, on_controls, rows)
##   pause.open_settings(settings_res)
##
## The settings control is duck-typed: bind(res), open(),
## and add_extra_row(row) are called only when the control
## has those methods, and applied / closed /
## controls_requested are connected only when it has those
## signals. A bare Control is a legal settings surface.
## Junk is inert, never a script error: origin and panel
## ids normalize, wrong-arity actions and duck-typed seams
## (bind/open/load/add_extra_row/label/entry) are skipped,
## freed/junk panels read closed, rebuilding settings never
## double-connects controls_requested, blank button names
## read shipped, junk label returns keep the old label
## (numbers stringify), and junk entry labels/keys skip.

## Panel a subpanel was opened from: "pause", "main", "hub",
## or "" for no origin (Close resumes play).
var origin := ""
var settings_ui: Control
var _controls_host: Control
var _controls_fn := Callable()

static func _callable0(action: Variant) -> bool:
	return action is Callable and action.is_valid() \
		and action.get_argument_count() == 0

static func _method_arity(obj: Object, method: String) -> int:
	if obj == null or not obj.has_method(method):
		return -1
	return Callable(obj, method).get_argument_count()

static func _signal_arity(obj: Object, sig: String) -> int:
	for entry in obj.get_signal_list():
		if entry["name"] == sig:
			return entry["args"].size()
	return -1

## Connect only when the callable can take the signal's
## arguments; fewer is fine, more would error on emit.
static func _connectable(obj: Object, sig: String,
		action: Callable) -> bool:
	return action.is_valid() and obj.has_signal(sig) \
		and action.get_argument_count() <= _signal_arity(obj, sig) \
		and not obj.is_connected(sig, action)


func open_from(from: String, action: Callable) -> void:
	origin = from.strip_edges()
	if _callable0(action):
		action.call()


## Consume the origin: where Back/Close should return.
func take_origin() -> String:
	var taken := origin
	origin = ""
	return taken


func clear_origin() -> void:
	origin = ""


func settings_open() -> bool:
	return settings_ui != null and is_instance_valid(settings_ui) \
		and settings_ui.visible


static func any_open(controls: Array) -> bool:
	for control in controls:
		if typeof(control) == TYPE_OBJECT \
				and is_instance_valid(control) \
				and control is CanvasItem and control.visible:
			return true
	return false


## Forced-choice panels: a choice the game is waiting on.
## User toggles (pause/bag/settings, Esc, Android back)
## must never replace one, or the choice and its
## continuation are lost. Internal flow still advances
## forced to forced through the game's own open calls;
## this gate is user entry. The forced list is caller
## data: panel ids the caller cannot afford to lose.
static func is_forced(panel_id: String,
		forced: Array) -> bool:
	var clean := panel_id.strip_edges()
	if clean == "":
		return false
	for entry in forced:
		if entry is String and entry.strip_edges() == clean:
			return true
	return false


## True when a user toggle may open next_id over the
## current panel. Ordinary panels switch freely; a
## hidden or same-id current panel never blocks.
static func can_user_replace(current_id: String,
		current_visible: bool, next_id: String,
		forced: Array) -> bool:
	if not current_visible \
			or current_id.strip_edges() == next_id.strip_edges():
		return true
	return not is_forced(current_id, forced)


## Freeze a spawned subtree in pause even when its host
## is PROCESS_MODE_ALWAYS: projectiles, arcs and dust
## parented to an always-live host otherwise fly and
## hit behind panels. Returns the node for chaining;
## null in, null out.
static func freeze(node: Node) -> Node:
	if node == null or not is_instance_valid(node):
		return null
	node.process_mode = Node.PROCESS_MODE_PAUSABLE
	for child in node.get_children():
		freeze(child)
	return node

## Host the caller's settings control once: parent it, keep it
## live while the tree is paused, give its panel a dark style
## (a transparent default panel floats sliders over the world),
## then wire whatever duck-typed surface it offers. Save/Back
## semantics live in the control; the caller applies and
## returns to origin. Extra rows are the caller's controls.
func build_settings_ui(layer: Node, control: Control,
		settings_res: Resource = null,
		on_applied: Callable = Callable(),
		on_closed: Callable = Callable(),
		on_controls: Callable = Callable(),
		extra_rows: Array = []) -> Control:
	settings_ui = control
	if settings_ui == null:
		return null
	if settings_ui.name == "" or settings_ui.name.begins_with("@"):
		settings_ui.name = "SettingsUI"
	settings_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	if layer != null and settings_ui.get_parent() == null:
		layer.add_child(settings_ui)
	_style_dark_panel(settings_ui)
	if settings_res != null \
			and _method_arity(settings_ui, "bind") == 1:
		settings_ui.call("bind", settings_res)
	if _connectable(settings_ui, "applied", on_applied):
		settings_ui.connect("applied", on_applied)
	if _connectable(settings_ui, "closed", on_closed):
		settings_ui.connect("closed", on_closed)
	if _callable0(on_controls) \
			and settings_ui.has_signal("controls_requested") \
			and _signal_arity(settings_ui,
				"controls_requested") >= 0:
		if not (_controls_host == settings_ui
				and _controls_fn.is_valid()):
			if _controls_host != null \
					and is_instance_valid(_controls_host) \
					and _controls_fn.is_valid() \
					and _controls_host.has_signal(
						"controls_requested") \
					and _controls_host.is_connected(
						"controls_requested", _controls_fn):
				_controls_host.disconnect(
					"controls_requested", _controls_fn)
			var hosted := settings_ui
			_controls_host = settings_ui
			_controls_fn = func() -> void:
				hosted.visible = false
				on_controls.call()
			settings_ui.connect("controls_requested", _controls_fn)
	if _method_arity(settings_ui, "add_extra_row") == 1:
		for row in extra_rows:
			settings_ui.call("add_extra_row", row)
	return settings_ui


func _style_dark_panel(control: Control) -> void:
	var panels: Array = []
	if control is PanelContainer:
		panels.append(control)
	for child in control.get_children():
		if child is PanelContainer:
			panels.append(child)
	for panel in panels:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.05, 0.05, 0.09, 0.94)
		style.border_color = Color(0.85, 0.65, 0.2)
		style.set_border_width_all(2)
		style.set_corner_radius_all(14)
		style.content_margin_left = 18
		style.content_margin_right = 18
		style.content_margin_top = 14
		style.content_margin_bottom = 14
		panel.add_theme_stylebox_override("panel", style)


## Load before bind, every open: sliders show saved values,
## never stale defaults. Duck-typed like build_settings_ui;
## a control with no open() is simply shown.
func open_settings(settings_res: Resource = null) -> bool:
	if settings_ui == null or not is_instance_valid(settings_ui):
		return false
	if settings_res != null \
			and _method_arity(settings_res, "load_settings") == 0:
		settings_res.call("load_settings")
	if settings_res != null \
			and _method_arity(settings_ui, "bind") == 1:
		settings_ui.call("bind", settings_res)
	if _method_arity(settings_ui, "open") == 0:
		settings_ui.call("open")
	else:
		settings_ui.visible = true
	return true


## A settings extra-row button whose press returns its new
## label (texture quality and the like).
func label_button(button_name: String, text: String,
		on_press: Callable) -> Button:
	var button := Button.new()
	var clean_name := button_name.strip_edges()
	button.name = clean_name if clean_name != "" else "LabelButton"
	button.text = text
	button.pressed.connect(func() -> void:
		if _callable0(on_press):
			var next: Variant = on_press.call()
			if next is String and next.strip_edges() != "":
				button.text = next
			elif (next is int or next is float) \
					and not (next is bool) \
					and is_finite(float(next)):
				button.text = str(next))
	return button


## Pause entries in order: Resume first, then the caller's
## subpanels wrapped with origin "pause" so their Back
## returns here, then the exits clearing origin. Entries are
## [label, Callable] pairs. subpanels and exits are arrays of
## {"label": ..., "key": ...} dicts naming keys in actions;
## exits defaults to Main Menu / Exit to Home. Rows whose
## action is missing or not a Callable are skipped, so a
## game wires only the panels it has.
func pause_entries(actions: Dictionary, subpanels: Array = [],
		exits: Array = []) -> Array:
	var entries: Array = []
	_append_entry(entries, "Resume", actions.get("resume"))
	for row in subpanels:
		var label := _row_label(row)
		var action: Variant = actions.get(_row_key(row))
		if label == "" or not _callable0(action):
			continue
		var sub_action: Callable = action
		entries.append([label, func() -> void:
			open_from("pause", sub_action)])
	var exit_rows := exits
	if exit_rows.is_empty():
		exit_rows = [
			{"label": "Main Menu", "key": "main_menu"},
			{"label": "Exit to Home", "key": "exit"},
		]
	for row in exit_rows:
		var label := _row_label(row)
		var action: Variant = actions.get(_row_key(row))
		if label == "" or not _callable0(action):
			continue
		var exit_action: Callable = action
		entries.append([label, func() -> void:
			clear_origin()
			exit_action.call()])
	return entries


func _append_entry(entries: Array, label: String,
		action: Variant) -> void:
	if _callable0(action):
		entries.append([label, action])


static func _row_label(row: Variant) -> String:
	var value: Variant = null
	if row is Dictionary:
		value = row.get("label", "")
	elif row is Array and row.size() >= 1:
		value = row[0]
	return value.strip_edges() if value is String else ""


static func _row_key(row: Variant) -> String:
	var value: Variant = null
	if row is Dictionary:
		value = row.get("key", "")
	elif row is Array and row.size() >= 2:
		value = row[1]
	return value.strip_edges() if value is String else ""
