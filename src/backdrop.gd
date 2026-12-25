extends CanvasLayer
## Painted static backdrop plates, portrait and wide.
## One plate per stage scene, picked by viewport aspect,
## swapped live when the player flips orientation. The
## plate is unlit 2D behind the 3D; the scene BG_COLOR
## stays as the fallback if a texture cannot load, so a
## missing asset degrades to the old flat sky, never a
## crash or a void. Roster gets no plate by law: the
## card is the picture. Map plate landed 2026-12-25 on
## Micheal's word, reversing the fog-law exception: the
## horizon sits behind the fogged terrain field.

const SCENES := ["title", "battle", "lab", "farm", "map"]
const OVERSCAN := 0.08
## Old flat sky per scene, shown if a plate cannot load.
## Scenes set Environment BG_CANVAS so this layer renders
## behind the 3D; without it the plate would cover the
## world, verified eyes-on in the render walk.
const FALLBACK := {
	"title": Color(0.10, 0.09, 0.24),
	"battle": Color(0.45, 0.65, 0.85),
	"lab": Color(0.16, 0.14, 0.34),
	"farm": Color(0.40, 0.62, 0.82),
	"map": Color(0.24, 0.28, 0.48),
}

var _scene_name := ""
var _rect: TextureRect
var _cache: Dictionary = {}


## Pure: which plate orientation a viewport size wants.
## Square reads portrait; the reference frame is tall.
static func orientation_for(size: Vector2) -> String:
	return "wide" if size.x > size.y else "portrait"


## Pure: shipped texture path for a scene at a size.
## Unknown scenes return empty, the fallback signal.
static func path_for(scene_name: String, size: Vector2) -> String:
	if not SCENES.has(scene_name):
		return ""
	return "res://assets/backgrounds/bg_%s_%s.webp" % [
		scene_name, orientation_for(size)]


static func is_known(scene_name: String) -> bool:
	return SCENES.has(scene_name)


## Install a backdrop under a scene root. Returns the
## layer, or null for an unknown scene name, leaving the
## scene exactly as it was.
static func install(parent: Node, scene_name: String) -> CanvasLayer:
	if parent == null or not is_known(scene_name):
		return null
	var layer = load("res://src/backdrop.gd").new()
	layer._scene_name = scene_name
	parent.add_child(layer)
	return layer


func _ready() -> void:
	layer = -10
	var fallback := ColorRect.new()
	fallback.name = "BackdropFallback"
	fallback.color = FALLBACK.get(_scene_name, Color(0.10, 0.09, 0.24))
	fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fallback.anchor_left = -OVERSCAN
	fallback.anchor_top = -OVERSCAN
	fallback.anchor_right = 1.0 + OVERSCAN
	fallback.anchor_bottom = 1.0 + OVERSCAN
	fallback.set_meta("no_screen_scale", true)
	add_child(fallback)
	_rect = TextureRect.new()
	_rect.name = "BackdropPlate"
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	# Overscan past every edge so cover crop and any small
	# parallax never show a seam.
	_rect.anchor_left = -OVERSCAN
	_rect.anchor_top = -OVERSCAN
	_rect.anchor_right = 1.0 + OVERSCAN
	_rect.anchor_bottom = 1.0 + OVERSCAN
	_rect.offset_left = 0.0
	_rect.offset_top = 0.0
	_rect.offset_right = 0.0
	_rect.offset_bottom = 0.0
	_rect.set_meta("no_screen_scale", true)
	add_child(_rect)
	get_viewport().size_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	if _rect == null:
		return
	var size := get_viewport().get_visible_rect().size
	var path := path_for(_scene_name, size)
	if path == "":
		_rect.visible = false
		return
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var tex: Texture2D = _cache[path]
	_rect.texture = tex
	_rect.visible = tex != null
