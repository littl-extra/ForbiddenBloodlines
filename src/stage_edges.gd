extends RefCounted
## Stage edge dressing: hard stage rectangles melt into
## the painted plates instead of ending in a ruled line.
## One grammar everywhere: a gradient skirt (opaque at
## the stage edge, transparent a few units out) plus,
## where the stage has height, a sloped earth bank. No
## props, no clutter, nothing on a plot: the edge itself
## is the dressing. Colors are palette swatches only.

const Palette = preload("res://src/palette.gd")

## Per-scene skirt rows. half is the stage footprint half
## extents in world units, fade is how far the melt runs
## past it, y is the skirt plane height. Farm half is the
## yard box footprint at world scale; battle half is the
## hex field; lab half is the slab.
const SKIRTS := {
	"farm": {
		"half": Vector2(15.75, 14.25), "fade": 16.0,
		"color": Color(0.30, 0.44, 0.24), "y": -0.50,
		"bank_run": 2.4, "bank_top_y": -0.18,
		"bank_color": Color(0.30, 0.44, 0.24),
	},
	"fight": {
		"half": Vector2(11.0, 8.6), "fade": 6.0,
		"color": Color(0.091, 0.171, 0.099),
		"y": -0.30,
		"bank_run": 0.0, "bank_top_y": 0.0,
		"bank_color": Palette.CLIFF_EARTH,
	},
	"lab": {
		"half": Vector2(4.4, 3.2), "fade": 7.0,
		"color": Palette.INDIGO_STONE, "y": -0.56,
		"bank_run": 0.0, "bank_top_y": 0.0,
		"bank_color": Palette.INDIGO_STONE,
	},
}

## Map horizon depth fog: distant fog hexes melt into
## the plate sky instead of ending in a straight diagonal.
## Begin sits past the reveal radius so explored ground
## and the warband never wash out.
const MAP_FOG_BEGIN := 16.0
const MAP_FOG_END := 44.0


static func skirt_spec(scene_name: String) -> Dictionary:
	return SKIRTS.get(scene_name, {})


## Pure melt curve: 1 at the stage edge, 0 at fade end,
## smooth both ends so neither boundary draws a line.
static func skirt_alpha(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return pow(1.0 - x, 1.6)


## Ring mesh between an inner rect (alpha 1) and an outer
## rect (alpha 0), flat at y. Vertex color carries the
## melt; material is unshaded so the skirt agrees with
## the plate value instead of catching its own light.
static func build_skirt(parent: Node3D, scene_name: String,
		center := Vector3.ZERO) -> MeshInstance3D:
	var spec := skirt_spec(scene_name)
	if spec.is_empty() or parent == null:
		return null
	var half: Vector2 = spec["half"]
	var fade := float(spec["fade"])
	var color: Color = spec["color"]
	var y := float(spec["y"])
	var node := MeshInstance3D.new()
	node.name = "StageSkirt_" + scene_name
	node.mesh = _ring_mesh(half, half + Vector2(fade, fade),
		y, y, color, 1.0, 0.0)
	node.position = center
	node.material_override = _skirt_material()
	parent.add_child(node)
	return node


## Sloped bank from the stage edge down to the skirt
## plane: the slab side reads as earth, not a box wall.
static func build_bank(parent: Node3D, scene_name: String,
		center := Vector3.ZERO) -> MeshInstance3D:
	var spec := skirt_spec(scene_name)
	if spec.is_empty() or parent == null:
		return null
	var run := float(spec["bank_run"])
	if run <= 0.0:
		return null
	var half: Vector2 = spec["half"]
	var node := MeshInstance3D.new()
	node.name = "StageBank_" + scene_name
	node.mesh = _ring_mesh(half, half + Vector2(run, run),
		float(spec["bank_top_y"]), float(spec["y"]) + 0.02,
		spec["bank_color"], 1.0, 1.0)
	node.position = center
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	parent.add_child(node)
	return node


## One call per stage: bank where the stage has height,
## skirt everywhere. Returns the pieces built.
static func dress(parent: Node3D, scene_name: String,
		center := Vector3.ZERO) -> Array:
	var built: Array = []
	var bank := build_bank(parent, scene_name, center)
	if bank != null:
		built.append(bank)
	var skirt := build_skirt(parent, scene_name, center)
	if skirt != null:
		built.append(skirt)
	return built


## Depth fog for the map horizon, palette colored.
static func apply_map_fog(environment: Environment) -> void:
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(
		Palette.DAWN_VIOLET.lightened(0.18), 1.0)
	environment.fog_depth_begin = MAP_FOG_BEGIN
	environment.fog_depth_end = MAP_FOG_END
	environment.fog_depth_curve = 1.2


## 2D gradient field for dead side space (roster card
## sides, title footer ground): indigo stone at the
## named edge melting to transparent. Pure draw, eats
## no taps, sits behind every control on its layer.
static func gradient_field(parent: Node, anchor_l: float,
		anchor_t: float, anchor_r: float, anchor_b: float,
		from_left: bool, strength := 0.72) -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(Palette.INDIGO_STONE, strength))
	gradient.set_color(1, Color(Palette.INDIGO_STONE, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill_from = Vector2(0.0, 0.5) if from_left \
		else Vector2(1.0, 0.5)
	tex.fill_to = Vector2(1.0, 0.5) if from_left \
		else Vector2(0.0, 0.5)
	var rect := TextureRect.new()
	rect.name = "EdgeGradient"
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.anchor_left = anchor_l
	rect.anchor_top = anchor_t
	rect.anchor_right = anchor_r
	rect.anchor_bottom = anchor_b
	rect.set_meta("no_screen_scale", true)
	parent.add_child(rect)
	return rect


## Bottom ground gradient: deep indigo rising from the
## lower edge so footer words sit on night, not sky.
static func bottom_gradient(parent: Node,
		strength := 0.72) -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(Palette.DEEP_INDIGO, 0.0))
	gradient.set_color(1, Color(Palette.DEEP_INDIGO, strength))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	var rect := TextureRect.new()
	rect.name = "EdgeBottomGradient"
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.anchor_left = 0.0
	rect.anchor_top = 0.72
	rect.anchor_right = 1.0
	rect.anchor_bottom = 1.0
	rect.set_meta("no_screen_scale", true)
	parent.add_child(rect)
	return rect


## HUD words over plates carry the indigo shadow.
## One helper so the rule cannot drift per label.
static func shadow_label(label: Label) -> void:
	label.add_theme_color_override("font_shadow_color",
		Palette.TEXT_SHADOW)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)


static func _skirt_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


## Quad ring: four trapezoid strips plus four corner
## quads, inner rect to outer rect. Winding faces up.
static func _ring_mesh(inner: Vector2, outer: Vector2,
		inner_y: float, outer_y: float, color: Color,
		inner_alpha: float, outer_alpha: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var normals := PackedVector3Array()
	# Corner order: (+,+), (-,+), (-,-), (+,-) in xz.
	var signs := [Vector2(1, 1), Vector2(-1, 1),
		Vector2(-1, -1), Vector2(1, -1)]
	var inner_pts: Array = []
	var outer_pts: Array = []
	for s in signs:
		inner_pts.append(Vector3(s.x * inner.x, inner_y,
			s.y * inner.y))
		outer_pts.append(Vector3(s.x * outer.x, outer_y,
			s.y * outer.y))
	var ci := Color(color, inner_alpha)
	var co := Color(color, outer_alpha)
	for i in range(4):
		var j := (i + 1) % 4
		# Strip quad inner[i], inner[j], outer[j], outer[i].
		var quad := [inner_pts[i], inner_pts[j],
			outer_pts[j], outer_pts[i]]
		var quad_colors := [ci, ci, co, co]
		for idx in [0, 1, 2, 0, 2, 3]:
			verts.append(quad[idx])
			colors.append(quad_colors[idx])
			normals.append(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,
		arrays)
	return mesh
