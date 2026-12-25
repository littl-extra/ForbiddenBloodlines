class_name HudKit
extends Control
## HUD Kit: generic bars, resource chips, timer, objectives,
## toast queue and banner. Data in, signals out. Zero
## dependencies; drop the folder into any project.
##
##   var hud := HudKit.install(self)
##   hud.set_bar({"id": "hp", "label": "Health", "value": 72,
##       "max": 100, "color": Color(0.85, 0.25, 0.25),
##       "shield": 15, "overheal": 0})
##   hud.set_bar("xp", 40, 100)            # shorthand form
##   hud.set_chip("coins", 250, {"label": "Coins"})
##   hud.set_timer(95, {"running": true})  # shows 01:35
##   hud.set_objectives(["Reach the gate",
##       {"text": "Find the key", "done": true}])
##   hud.toast("Saved")
##   hud.banner("Wave 2", "Hold the line")
##
## Values are clamped and malformed input is coerced, never a
## crash: NaN/inf become 0, numeric strings parse, max <= 0
## becomes 1, value clamps into 0..max, shield/overheal clamp
## into 0..max. Time-driven parts advance in _process, and also
## via tick(delta) so hosts and tests can drive them manually.

signal toast_shown(text: String)
signal toast_done(text: String)
signal banner_shown(text: String)
signal banner_done(text: String)
signal timer_finished

const MIN_TOUCH := 44.0
const _BG := Color(0.05, 0.07, 0.10, 0.82)
const _SURFACE := Color(0.10, 0.13, 0.18, 0.92)
const _TEXT := Color(0.94, 0.96, 0.98)
const _MUTED := Color(0.68, 0.74, 0.82)
const _ACCENT := Color(0.21, 0.95, 0.85)
const _BORDER := Color(0.30, 0.38, 0.48, 0.9)
const _SHIELD := Color(0.45, 0.75, 1.0, 0.95)
const _OVERHEAL := Color(0.55, 1.0, 0.75, 0.95)
const _BAR_TRACK := Color(0.04, 0.05, 0.07, 0.95)


## One bar's drawn strip: track, fill, shield segment after the
## fill, overheal segment after that. Pure view of normalized data.
class BarView:
	extends Control
	var data: Dictionary = {}

	func _init(bar_data: Dictionary = {}) -> void:
		data = bar_data
		custom_minimum_size = Vector2(240, 18)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_data(bar_data: Dictionary) -> void:
		data = bar_data
		queue_redraw()

	func fraction() -> float:
		var mx := maxf(1.0, float(data.get("max", 1.0)))
		return clampf(float(data.get("value", 0.0)) / mx, 0.0, 1.0)

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, Color(0.04, 0.05, 0.07, 0.95))
		var mx := maxf(1.0, float(data.get("max", 1.0)))
		var x := 0.0
		var fill_w := size.x * clampf(float(data.get("value", 0.0)) / mx, 0.0, 1.0)
		if fill_w > 0.0:
			draw_rect(Rect2(0, 0, fill_w, size.y),
				data.get("color", Color(0.21, 0.95, 0.85)))
		x = fill_w
		var shield_w := minf(size.x - x,
			size.x * clampf(float(data.get("shield", 0.0)) / mx, 0.0, 1.0))
		if shield_w > 0.0:
			draw_rect(Rect2(x, 0, shield_w, size.y),
				Color(0.45, 0.75, 1.0, 0.95))
		x += shield_w
		var over_w := minf(size.x - x,
			size.x * clampf(float(data.get("overheal", 0.0)) / mx, 0.0, 1.0))
		if over_w > 0.0:
			draw_rect(Rect2(x, 0, over_w, size.y),
				Color(0.55, 1.0, 0.75, 0.95))
		draw_rect(rect, Color(0.30, 0.38, 0.48, 0.9), false, 1.0)


var _bars: Dictionary = {}  # id -> normalized dict
var _bar_order: Array = []
var _chips: Dictionary = {}
var _chip_order: Array = []
var _objectives: Array = []  # {text, done}
var _timer_seconds := 0.0
var _timer_running := false
var _timer_count_down := true
var _timer_label_text := ""
var _timer_finished_fired := false
var _toast_queue: Array = []  # {text, duration}
var _toast_current: Dictionary = {}
var _toast_left := 0.0
var _banner_queue: Array = []  # {text, subtitle, duration}
var _banner_current: Dictionary = {}
var _banner_left := 0.0

var _bars_box: VBoxContainer
var _chips_box: HBoxContainer
var _timer_label: Label
var _objectives_box: VBoxContainer
var _toast_panel: PanelContainer
var _toast_label: Label
var _banner_panel: PanelContainer
var _banner_label: Label
var _banner_sub_label: Label
var _bar_views: Dictionary = {}
var _bar_labels: Dictionary = {}
var _chip_labels: Dictionary = {}
var _ui_built := false


## One-line install: creates, options, parents, returns instance.
## opts: bars (Array of dicts), chips (Array), objectives (Array),
## timer (seconds), full_rect (bool, default true).
static func install(parent: Node, opts: Dictionary = {}) -> HudKit:
	if parent == null:
		return null
	var inst := HudKit.new()
	inst.apply_options(opts)
	parent.add_child(inst)
	if bool(opts.get("full_rect", true)):
		inst.set_anchors_preset(Control.PRESET_FULL_RECT)
	return inst


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()


func apply_options(opts: Dictionary) -> void:
	if opts == null:
		return
	if opts.has("bars") and opts["bars"] is Array:
		for entry in opts["bars"]:
			set_bar(entry)
	if opts.has("chips") and opts["chips"] is Array:
		for entry in opts["chips"]:
			set_chip(entry)
	if opts.has("objectives") and opts["objectives"] is Array:
		set_objectives(opts["objectives"])
	if opts.has("timer"):
		set_timer(_to_number(opts["timer"]),
			opts.get("timer_opts", {}) if opts.get("timer_opts", {}) is Dictionary else {})


func _process(delta: float) -> void:
	tick(delta)


## Advance timer, toast and banner by delta seconds. Called from
## _process; hosts/tests may call it directly for determinism.
func tick(delta: float) -> void:
	if is_nan(delta) or is_inf(delta) or delta <= 0.0:
		return
	if _timer_running:
		if _timer_count_down:
			_timer_seconds = maxf(0.0, _timer_seconds - delta)
			if _timer_seconds <= 0.0:
				_timer_running = false
				if not _timer_finished_fired:
					_timer_finished_fired = true
					timer_finished.emit()
		else:
			_timer_seconds += delta
		_refresh_timer_label()
	if not _toast_current.is_empty():
		_toast_left -= delta
		if _toast_left <= 0.0:
			var done_text := str(_toast_current.get("text", ""))
			_toast_current = {}
			_toast_panel.visible = false
			toast_done.emit(done_text)
			_show_next_toast()
	if not _banner_current.is_empty():
		_banner_left -= delta
		if _banner_left <= 0.0:
			var done_banner := str(_banner_current.get("text", ""))
			_banner_current = {}
			_banner_panel.visible = false
			banner_done.emit(done_banner)
			_show_next_banner()


# --- Bars ---------------------------------------------------------

## set_bar(dict) or set_bar(id, value, max, opts). Re-setting an
## existing id merges: fields you omit keep their previous value
## in dict form; shorthand form sets value/max and merges opts.
func set_bar(id_or_data: Variant, value: Variant = null,
		max_value: Variant = null, opts: Dictionary = {}) -> bool:
	var incoming: Dictionary
	if id_or_data is Dictionary:
		incoming = (id_or_data as Dictionary).duplicate(true)
	elif id_or_data is String and str(id_or_data).strip_edges() != "":
		incoming = opts.duplicate(true) if opts != null else {}
		incoming["id"] = str(id_or_data).strip_edges()
		if value != null:
			incoming["value"] = value
		if max_value != null:
			incoming["max"] = max_value
	else:
		return false
	var id := str(incoming.get("id", "")).strip_edges()
	if id == "":
		return false
	var merged: Dictionary = (_bars.get(id, {}) as Dictionary).duplicate(true)
	for key in incoming.keys():
		merged[key] = incoming[key]
	merged["id"] = id
	var bar := _normalize_bar(merged)
	if not _bars.has(id):
		_bar_order.append(id)
	_bars[id] = bar
	_refresh_bars()
	return true


func get_bar(id: String) -> Dictionary:
	if not _bars.has(id):
		return {}
	return (_bars[id] as Dictionary).duplicate(true)


func has_bar(id: String) -> bool:
	return _bars.has(id)


func bar_ids() -> Array:
	return _bar_order.duplicate()


func bar_fraction(id: String) -> float:
	if not _bars.has(id):
		return 0.0
	var bar: Dictionary = _bars[id]
	return clampf(float(bar["value"]) / maxf(1.0, float(bar["max"])), 0.0, 1.0)


func remove_bar(id: String) -> bool:
	if not _bars.has(id):
		return false
	_bars.erase(id)
	_bar_order.erase(id)
	_refresh_bars()
	return true


func clear_bars() -> void:
	_bars.clear()
	_bar_order.clear()
	_refresh_bars()


func get_bar_view(id: String) -> Control:
	return _bar_views.get(id, null)


func _normalize_bar(d: Dictionary) -> Dictionary:
	var mx := _to_number(d.get("max", 100.0))
	if mx <= 0.0:
		mx = 1.0
	var id := str(d.get("id", "")).strip_edges()
	var label := str(d.get("label", "")).strip_edges()
	return {
		"id": id,
		"label": label if label != "" else id,
		"value": clampf(_to_number(d.get("value", 0.0)), 0.0, mx),
		"max": mx,
		"color": _to_color(d.get("color", null)),
		"shield": clampf(_to_number(d.get("shield", 0.0)), 0.0, mx),
		"overheal": clampf(_to_number(d.get("overheal", 0.0)), 0.0, mx),
	}


# --- Chips --------------------------------------------------------

## set_chip(dict) or set_chip(id, value, opts). Value may be a
## number or a string; label defaults to the id.
func set_chip(id_or_data: Variant, value: Variant = null,
		opts: Dictionary = {}) -> bool:
	var incoming: Dictionary
	if id_or_data is Dictionary:
		incoming = (id_or_data as Dictionary).duplicate(true)
	elif id_or_data is String and str(id_or_data).strip_edges() != "":
		incoming = opts.duplicate(true) if opts != null else {}
		incoming["id"] = str(id_or_data).strip_edges()
		if value != null:
			incoming["value"] = value
	else:
		return false
	var id := str(incoming.get("id", "")).strip_edges()
	if id == "":
		return false
	var merged: Dictionary = (_chips.get(id, {}) as Dictionary).duplicate(true)
	for key in incoming.keys():
		merged[key] = incoming[key]
	merged["id"] = id
	var label := str(merged.get("label", "")).strip_edges()
	var chip := {
		"id": id,
		"label": label if label != "" else id,
		"value": merged.get("value", 0),
		"color": _to_color(merged.get("color", null)),
	}
	if not _chips.has(id):
		_chip_order.append(id)
	_chips[id] = chip
	_refresh_chips()
	return true


func get_chip(id: String) -> Dictionary:
	if not _chips.has(id):
		return {}
	return (_chips[id] as Dictionary).duplicate(true)


func chip_ids() -> Array:
	return _chip_order.duplicate()


func remove_chip(id: String) -> bool:
	if not _chips.has(id):
		return false
	_chips.erase(id)
	_chip_order.erase(id)
	_refresh_chips()
	return true


func clear_chips() -> void:
	_chips.clear()
	_chip_order.clear()
	_refresh_chips()


func chip_text(id: String) -> String:
	if not _chips.has(id):
		return ""
	var chip: Dictionary = _chips[id]
	return "%s: %s" % [str(chip["label"]), _fmt_value(chip["value"])]


# --- Timer --------------------------------------------------------

## opts: running (bool), count_down (bool, default true),
## label (prefix string). Setting a positive countdown re-arms
## the timer_finished signal.
func set_timer(seconds: float, opts: Dictionary = {}) -> void:
	var clean := _to_number(seconds)
	_timer_seconds = maxf(0.0, clean)
	if opts != null:
		if opts.has("count_down"):
			_timer_count_down = _to_bool(opts["count_down"])
		if opts.has("label"):
			_timer_label_text = str(opts["label"]).strip_edges()
		if opts.has("running"):
			_timer_running = _to_bool(opts["running"])
	if _timer_seconds > 0.0:
		_timer_finished_fired = false
	_refresh_timer_label()


func get_timer_seconds() -> float:
	return _timer_seconds


func is_timer_running() -> bool:
	return _timer_running


func set_timer_running(running: bool) -> void:
	_timer_running = running


func start_timer() -> void:
	_timer_running = true


func pause_timer() -> void:
	_timer_running = false


## "mm:ss" (minutes may pass 59: 3661s -> "61:01", no wrap).
static func format_time(seconds: float) -> String:
	var total := int(maxf(0.0, _to_number(seconds)))
	return "%02d:%02d" % [total / 60, total % 60]


func timer_text() -> String:
	var body := format_time(_timer_seconds)
	return (_timer_label_text + " " + body) if _timer_label_text != "" else body


func get_timer_label() -> Label:
	return _timer_label


# --- Objectives ---------------------------------------------------

## Entries: strings, or dicts {text|label, done, progress}.
## A progress string like "2/5" is appended in parentheses.
func set_objectives(entries: Array) -> void:
	_objectives.clear()
	if entries != null:
		for entry in entries:
			var obj := _normalize_objective(entry)
			if not obj.is_empty():
				_objectives.append(obj)
	_refresh_objectives()


func add_objective(entry: Variant) -> bool:
	var obj := _normalize_objective(entry)
	if obj.is_empty():
		return false
	_objectives.append(obj)
	_refresh_objectives()
	return true


## Mark done by index (int) or exact text (String).
func complete_objective(which: Variant) -> bool:
	var idx := -1
	if which is int or which is float:
		idx = int(which)
	elif which is String:
		for i in _objectives.size():
			if str(_objectives[i]["text"]) == str(which):
				idx = i
				break
	if idx < 0 or idx >= _objectives.size():
		return false
	_objectives[idx]["done"] = true
	_refresh_objectives()
	return true


func get_objectives() -> Array:
	var out: Array = []
	for obj in _objectives:
		out.append((obj as Dictionary).duplicate(true))
	return out


func objective_count() -> int:
	return _objectives.size()


func clear_objectives() -> void:
	_objectives.clear()
	_refresh_objectives()


func _normalize_objective(entry: Variant) -> Dictionary:
	if entry is String:
		var text := str(entry).strip_edges()
		if text == "":
			return {}
		return {"text": text, "done": false, "progress": ""}
	if entry is Dictionary:
		var d: Dictionary = entry
		var text := str(d.get("text", d.get("label", ""))).strip_edges()
		if text == "":
			return {}
		return {
			"text": text,
			"done": _to_bool(d.get("done", false)),
			"progress": str(d.get("progress", "")).strip_edges(),
		}
	return {}


# --- Toast and banner ---------------------------------------------

## Queue a toast. Shows immediately when idle; emits toast_shown
## when it appears and toast_done when it leaves.
func toast(text: String, duration: float = 2.5) -> bool:
	var clean := text.strip_edges()
	if clean == "":
		return false
	_toast_queue.append({
		"text": clean,
		"duration": clampf(_to_number(duration), 0.1, 60.0),
	})
	if _toast_current.is_empty():
		_show_next_toast()
	return true


func current_toast() -> String:
	return str(_toast_current.get("text", ""))


func toast_queue_size() -> int:
	return _toast_queue.size()


func dismiss_toast() -> void:
	if _toast_current.is_empty():
		return
	var done_text := str(_toast_current.get("text", ""))
	_toast_current = {}
	_toast_panel.visible = false
	toast_done.emit(done_text)
	_show_next_toast()


func clear_toasts() -> void:
	_toast_queue.clear()
	_toast_current = {}
	if _toast_panel != null:
		_toast_panel.visible = false


func _show_next_toast() -> void:
	if _toast_queue.is_empty() or not _toast_current.is_empty():
		return
	_toast_current = _toast_queue.pop_front()
	_toast_left = float(_toast_current["duration"])
	_toast_label.text = str(_toast_current["text"])
	_toast_panel.visible = true
	toast_shown.emit(str(_toast_current["text"]))


## Queue a banner (big center message with optional subtitle).
## Emits banner_shown on appear, banner_done on leave.
func banner(text: String, subtitle: String = "",
		duration: float = 2.0) -> bool:
	var clean := text.strip_edges()
	if clean == "":
		return false
	_banner_queue.append({
		"text": clean,
		"subtitle": subtitle.strip_edges(),
		"duration": clampf(_to_number(duration), 0.1, 60.0),
	})
	if _banner_current.is_empty():
		_show_next_banner()
	return true


func current_banner() -> String:
	return str(_banner_current.get("text", ""))


func banner_queue_size() -> int:
	return _banner_queue.size()


func dismiss_banner() -> void:
	if _banner_current.is_empty():
		return
	var done_text := str(_banner_current.get("text", ""))
	_banner_current = {}
	_banner_panel.visible = false
	banner_done.emit(done_text)
	_show_next_banner()


func _show_next_banner() -> void:
	if _banner_queue.is_empty() or not _banner_current.is_empty():
		return
	_banner_current = _banner_queue.pop_front()
	_banner_left = float(_banner_current["duration"])
	_banner_label.text = str(_banner_current["text"])
	_banner_sub_label.text = str(_banner_current["subtitle"])
	_banner_sub_label.visible = str(_banner_current["subtitle"]) != ""
	_banner_panel.visible = true
	banner_shown.emit(str(_banner_current["text"]))


# --- Shared coercion ----------------------------------------------

static func _to_number(v: Variant) -> float:
	var out := 0.0
	match typeof(v):
		TYPE_INT, TYPE_FLOAT:
			out = float(v)
		TYPE_STRING:
			out = float(str(v).strip_edges())
		TYPE_BOOL:
			out = 1.0 if bool(v) else 0.0
		_:
			out = 0.0
	if is_nan(out) or is_inf(out):
		return 0.0
	return out


static func _to_bool(v: Variant) -> bool:
	match typeof(v):
		TYPE_BOOL:
			return bool(v)
		TYPE_INT, TYPE_FLOAT:
			return float(v) != 0.0
		TYPE_STRING:
			return str(v).strip_edges().to_lower() in ["true", "yes", "1", "on"]
		_:
			return false


static func _to_color(v: Variant) -> Color:
	if v is Color:
		return v
	if v is String and Color.html_is_valid(str(v).strip_edges()):
		return Color.html(str(v).strip_edges())
	if v is Array and (v as Array).size() >= 3:
		var a: Array = v
		return Color(
			clampf(_to_number(a[0]), 0.0, 1.0),
			clampf(_to_number(a[1]), 0.0, 1.0),
			clampf(_to_number(a[2]), 0.0, 1.0),
			clampf(_to_number(a[3]), 0.0, 1.0) if a.size() >= 4 else 1.0)
	return _ACCENT


static func _fmt_value(v: Variant) -> String:
	if v is float or v is int:
		var f := _to_number(v)
		if f == floorf(f):
			return str(int(f))
		return "%.1f" % f
	return str(v)


# --- UI construction ----------------------------------------------

static func _glass(bg: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(8.0)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	return sb


static func _label(text: String, size: int, color: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_ui() -> void:
	if _ui_built:
		return
	_ui_built = true

	var top_left := VBoxContainer.new()
	top_left.name = "TopLeft"
	top_left.set_anchors_preset(Control.PRESET_TOP_LEFT)
	top_left.offset_left = 14
	top_left.offset_top = 14
	top_left.offset_right = 360
	top_left.offset_bottom = 420
	top_left.add_theme_constant_override("separation", 8)
	top_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_left)

	_bars_box = VBoxContainer.new()
	_bars_box.add_theme_constant_override("separation", 6)
	_bars_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_left.add_child(_bars_box)

	_chips_box = HBoxContainer.new()
	_chips_box.add_theme_constant_override("separation", 6)
	_chips_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_left.add_child(_chips_box)

	_objectives_box = VBoxContainer.new()
	_objectives_box.add_theme_constant_override("separation", 2)
	_objectives_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_left.add_child(_objectives_box)

	_timer_label = _label("", 30, _TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_timer_label.name = "Timer"
	_timer_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_timer_label.anchor_left = 0.35
	_timer_label.anchor_right = 0.65
	_timer_label.offset_top = 10
	_timer_label.offset_bottom = 10 + MIN_TOUCH
	add_child(_timer_label)

	_banner_panel = PanelContainer.new()
	_banner_panel.name = "Banner"
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER)
	_banner_panel.anchor_left = 0.12
	_banner_panel.anchor_right = 0.88
	_banner_panel.anchor_top = 0.30
	_banner_panel.anchor_bottom = 0.48
	_banner_panel.add_theme_stylebox_override("panel",
		_glass(_BG, _ACCENT, 14))
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.visible = false
	add_child(_banner_panel)
	var banner_box := VBoxContainer.new()
	banner_box.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_box.add_theme_constant_override("separation", 4)
	banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.add_child(banner_box)
	_banner_label = _label("", 40, _TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner_box.add_child(_banner_label)
	_banner_sub_label = _label("", 19, _MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_banner_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner_box.add_child(_banner_sub_label)

	_toast_panel = PanelContainer.new()
	_toast_panel.name = "Toast"
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_panel.anchor_left = 0.18
	_toast_panel.anchor_right = 0.82
	_toast_panel.anchor_top = 0.86
	_toast_panel.anchor_bottom = 0.86
	_toast_panel.offset_top = -MIN_TOUCH
	_toast_panel.offset_bottom = 0
	_toast_panel.add_theme_stylebox_override("panel",
		_glass(_SURFACE, _BORDER, 10))
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	add_child(_toast_panel)
	_toast_label = _label("", 18, _TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_panel.add_child(_toast_label)

	_refresh_bars()
	_refresh_chips()
	_refresh_objectives()
	_refresh_timer_label()


func _refresh_bars() -> void:
	if not _ui_built or _bars_box == null:
		return
	for child in _bars_box.get_children():
		_bars_box.remove_child(child)
		child.queue_free()
	_bar_views.clear()
	_bar_labels.clear()
	for id in _bar_order:
		var bar: Dictionary = _bars[id]
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var text := "%s  %s / %s" % [str(bar["label"]),
			_fmt_value(bar["value"]), _fmt_value(bar["max"])]
		if float(bar["shield"]) > 0.0:
			text += "  (+%s)" % _fmt_value(bar["shield"])
		var label := _label(text, 15, _TEXT)
		row.add_child(label)
		_bar_labels[id] = label
		var view := BarView.new(bar.duplicate(true))
		view.name = "Bar_" + str(id)
		row.add_child(view)
		_bar_views[id] = view
		_bars_box.add_child(row)


func _refresh_chips() -> void:
	if not _ui_built or _chips_box == null:
		return
	for child in _chips_box.get_children():
		_chips_box.remove_child(child)
		child.queue_free()
	_chip_labels.clear()
	for id in _chip_order:
		var chip: Dictionary = _chips[id]
		var panel := PanelContainer.new()
		panel.name = "Chip_" + str(id)
		panel.custom_minimum_size = Vector2(0, 36)
		panel.add_theme_stylebox_override("panel",
			_glass(_SURFACE, chip["color"], 18))
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := _label(chip_text(str(id)), 16, _TEXT,
			HORIZONTAL_ALIGNMENT_CENTER)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		panel.add_child(label)
		_chip_labels[id] = label
		_chips_box.add_child(panel)


func _refresh_objectives() -> void:
	if not _ui_built or _objectives_box == null:
		return
	for child in _objectives_box.get_children():
		_objectives_box.remove_child(child)
		child.queue_free()
	for obj in _objectives:
		var done := bool(obj["done"])
		var text := ("✓ " if done else "• ") + str(obj["text"])
		if str(obj["progress"]) != "":
			text += " (%s)" % str(obj["progress"])
		_objectives_box.add_child(_label(text, 16,
			_MUTED if done else _TEXT))


func _refresh_timer_label() -> void:
	if _timer_label == null:
		return
	_timer_label.text = timer_text()
	_timer_label.visible = _timer_seconds > 0.0 or _timer_running \
		or _timer_label_text != ""
