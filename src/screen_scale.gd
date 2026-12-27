extends Node
## One scale rule for every screen, from the toolbox
## ui_scale addon. The game is authored at 720x1280
## portrait with expand stretch, so the canvas short
## side is 720 on the reference frame and on a tall
## phone alike: factor exactly 1, the pinned look
## untouched. A wider canvas (tablet portrait, a big
## desktop window) grows text instead of stranding
## phone-sized words in a wide frame, capped so fixed
## panels keep their words inside their frames. Text
## never shrinks below authored: readability is a
## floor, not a suggestion. Landscape swaps the canvas
## to 1280x720; screens declare a second rect with
## wide() and tall panels shrink to fit with fit().
##
## The autoload sweeps the current scene whenever a
## Control is added or the viewport changes size, one
## deferred sweep per frame at most, so panels built
## mid-game (settings, recipes, gambit editor) pay
## the same rule as the title. Authored size is read
## once into meta; later sweeps scale from authored,
## never from an already-scaled size, and shrinking
## back restores the authored word exactly. A control
## that must not move sets meta "no_screen_scale".

const UiScaleRule = preload("res://addons/ui_scale/ui_scale.gd")

const REF_SHORT := 720.0
const MAX_FACTOR := 1.3
const AUTHORED_META := "authored_font_size"
const OPT_OUT_META := "no_screen_scale"

var _sweep_pending := false


## Declare where a control sits in landscape. Portrait
## keeps whatever the screen placed.
static func wide(c: Control, al: float, at: float, ar: float, ab: float,
		l: float, t: float, r: float, b: float) -> void:
	c.set_meta("wide_rect", [al, at, ar, ab, l, t, r, b])


## A centered panel that shrinks when the canvas is shorter.
static func fit(c: Control) -> void:
	c.set_meta("fit_canvas", true)


static func is_wide(size: Vector2) -> bool:
	return size.x > size.y


## Pure: shift a rect inside the safe area, size kept.
## A rect wider than the safe area pins to its left edge.
static func clamp_into(rect: Rect2, safe: Rect2) -> Vector2:
	var shift := Vector2.ZERO
	if rect.position.x < safe.position.x:
		shift.x = safe.position.x - rect.position.x
	elif rect.end.x > safe.end.x:
		shift.x = safe.end.x - rect.end.x
	if rect.position.y < safe.position.y:
		shift.y = safe.position.y - rect.position.y
	elif rect.end.y > safe.end.y:
		shift.y = safe.end.y - rect.end.y
	return shift


static func layout(root_node: Node, size: Vector2,
		safe: Rect2 = Rect2()) -> void:
	if root_node == null:
		return
	var clamp_candidates: Array = []
	for node in root_node.find_children("*", "Control", true, false):
		var c := node as Control
		if c.has_meta("wide_rect"):
			if not c.has_meta("tall_rect"):
				c.set_meta("tall_rect", [c.anchor_left, c.anchor_top,
					c.anchor_right, c.anchor_bottom, c.offset_left,
					c.offset_top, c.offset_right, c.offset_bottom])
			var v: Array = c.get_meta(
				"wide_rect" if is_wide(size) else "tall_rect")
			c.anchor_left = v[0]
			c.anchor_top = v[1]
			c.anchor_right = v[2]
			c.anchor_bottom = v[3]
			c.offset_left = v[4]
			c.offset_top = v[5]
			c.offset_right = v[6]
			c.offset_bottom = v[7]
		if c.has_meta("fit_canvas") and c.size.x > 0.0 and c.size.y > 0.0:
			var s := minf(1.0, minf(size.x * 0.96 / c.size.x,
				size.y * 0.96 / c.size.y))
			c.pivot_offset = c.size / 2.0
			c.scale = Vector2(s, s)
		# Notches and gesture bars: declared rects and
		# top-level buttons shift inside the safe area.
		# Nested panel children ride their panel.
		if safe.size.x > 0.0 and (c.has_meta("wide_rect")
				or (c is Button and c.get_parent() is CanvasLayer)):
			if not c.has_meta("wide_rect"):
				if not c.has_meta("authored_offsets"):
					c.set_meta("authored_offsets", [c.offset_left,
						c.offset_top, c.offset_right, c.offset_bottom])
				var authored: Array = c.get_meta("authored_offsets")
				c.offset_left = authored[0]
				c.offset_top = authored[1]
				c.offset_right = authored[2]
				c.offset_bottom = authored[3]
			var rect := Rect2(
				Vector2(c.anchor_left * size.x + c.offset_left,
					c.anchor_top * size.y + c.offset_top),
				Vector2((c.anchor_right - c.anchor_left) * size.x
						+ c.offset_right - c.offset_left,
					(c.anchor_bottom - c.anchor_top) * size.y
						+ c.offset_bottom - c.offset_top))
			clamp_candidates.append([c, rect])
	if clamp_candidates.is_empty():
		return
	# One shift per edge, shared by every control that
	# intrudes on that edge: per-control clamp aligned
	# each bottom to the safe edge, so a stacked menu
	# collapsed onto itself and the lower door vanished
	# under the upper (title audit, 2026-12-27). The
	# worst visible intrusion sets the amount; hidden
	# panels ride the same shift so opening one does
	# not jump. A rect too big for the safe area on an
	# axis cannot fit it and does not move on that axis.
	for axis in 2:
		for side in 2:
			var amount := 0.0
			var visible_amount := 0.0
			var group: Array = []
			for entry in clamp_candidates:
				var c: Control = entry[0]
				var rect: Rect2 = entry[1]
				if rect.size[axis] > safe.size[axis]:
					continue
				var need := 0.0
				if side == 0 and rect.position[axis] \
						< safe.position[axis]:
					need = safe.position[axis] \
						- rect.position[axis]
				elif side == 1 and rect.end[axis] \
						> safe.end[axis]:
					need = safe.end[axis] - rect.end[axis]
				if need == 0.0:
					continue
				group.append(c)
				if absf(need) > absf(amount):
					amount = need
				if c.is_visible_in_tree() \
						and absf(need) > absf(visible_amount):
					visible_amount = need
			if visible_amount != 0.0:
				amount = visible_amount
			for c in group:
				if axis == 0:
					c.offset_left += amount
					c.offset_right += amount
				else:
					c.offset_top += amount
					c.offset_bottom += amount


func _orient() -> void:
	var window := get_window()
	var target := Vector2i(1280, 720) if is_wide(Vector2(window.size)) \
		else Vector2i(720, 1280)
	if window.content_scale_size != target:
		window.content_scale_size = target


## Pure: the one factor every screen pays. Grow-only
## from the 720 short side, capped, junk size reads
## as the reference frame.
static func factor_for(size: Vector2) -> float:
	return UiScaleRule.layout_factor(
		size, REF_SHORT, 1.0, MAX_FACTOR)


## Pure: an authored font size at a viewport size.
## Junk authored sizes pass through untouched.
static func font_for(base: int, size: Vector2) -> int:
	if base <= 0:
		return base
	return maxi(1, int(round(float(base) * factor_for(size))))


## Sweep a subtree: every Control carrying a font size
## override is set from its authored size. Controls
## without an override (theme-sized rows) are left to
## their theme; opt-outs are left alone entirely.
static func apply_to(root_node: Node, size: Vector2) -> void:
	if root_node == null:
		return
	var controls: Array = []
	if root_node is Control:
		controls.append(root_node)
	controls.append_array(
		root_node.find_children("*", "Control", true, false))
	for node in controls:
		var control := node as Control
		if control.has_meta(OPT_OUT_META):
			continue
		if not control.has_theme_font_size_override("font_size"):
			continue
		if not control.has_meta(AUTHORED_META):
			control.set_meta(AUTHORED_META,
				control.get_theme_font_size("font_size"))
		var authored := int(control.get_meta(AUTHORED_META))
		control.add_theme_font_size_override(
			"font_size", font_for(authored, size))


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
	get_viewport().size_changed.connect(_schedule_sweep)
	get_window().size_changed.connect(_orient)
	_orient()
	_schedule_sweep()


func _on_node_added(node: Node) -> void:
	if node is Control:
		_schedule_sweep()


func _schedule_sweep() -> void:
	if _sweep_pending:
		return
	_sweep_pending = true
	# Deferred: builders set font sizes after add_child
	# in the same frame; the sweep must read authored
	# sizes, not catch a control half-dressed.
	call_deferred("_sweep")


func _sweep() -> void:
	_sweep_pending = false
	var size := get_viewport().get_visible_rect().size
	# Safe area arrives in window pixels; canvas coords
	# scale by the stretch ratio. No notch, full rect,
	# no shift.
	var safe := Rect2(Vector2.ZERO, size)
	var window_size := Vector2(get_window().size)
	if window_size.x > 0.0 and window_size.y > 0.0:
		# Safe area is screen coordinates. Fullscreen on
		# the phone that equals the window; a desktop
		# window smaller than the screen must intersect,
		# or the clamp drags bottom buttons up-screen.
		var raw := Rect2(DisplayServer.get_display_safe_area())
		var window_rect := Rect2(
			Vector2(DisplayServer.window_get_position()),
			window_size)
		var inside := raw.intersection(window_rect)
		if inside.size.x > 0.0 and inside.size.y > 0.0:
			var ratio := size / window_size
			safe = Rect2(
				(inside.position - window_rect.position) * ratio,
				inside.size * ratio)
	# current_scene is null in render walks and probes;
	# the tree root always holds the scene either way.
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		scene_root = get_tree().root
	layout(scene_root, size, safe)
	apply_to(scene_root, size)
