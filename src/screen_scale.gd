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
## floor, not a suggestion. Landscape is not a layout
## this game has; the project locks sensor portrait,
## so rotation never strands a player sideways.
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
	apply_to(get_tree().current_scene,
		get_viewport().get_visible_rect().size)
