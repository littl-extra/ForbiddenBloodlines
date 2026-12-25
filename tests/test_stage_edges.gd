extends SceneTree
## Stage edge dressing pins: every stage melts into its
## plate by gradient skirt, bank, fog, or side field.
## No props, nothing on a plot, palette colors only.

const StageEdges = preload("res://src/stage_edges.gd")
const Palette = preload("res://src/palette.gd")

var passes := 0
var fails := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
		print("PASS ", label)
	else:
		fails += 1
		print("FAIL ", label)


func _init() -> void:
	# Melt curve: opaque at edge, gone at fade end,
	# monotonic, junk clamped. Positive and negative
	# control in one: it must pass at 0 and fail past 1.
	check("skirt alpha full at edge",
		StageEdges.skirt_alpha(0.0) == 1.0)
	check("skirt alpha zero at fade end",
		StageEdges.skirt_alpha(1.0) == 0.0)
	check("skirt alpha mid melts early",
		StageEdges.skirt_alpha(0.5) > 0.25
		and StageEdges.skirt_alpha(0.5) < 0.4)
	check("skirt alpha monotonic",
		StageEdges.skirt_alpha(0.25)
		> StageEdges.skirt_alpha(0.75))
	check("skirt alpha clamps junk low",
		StageEdges.skirt_alpha(-3.0) == 1.0)
	check("skirt alpha clamps junk high",
		StageEdges.skirt_alpha(9.0) == 0.0)

	# Every dressed stage has a sane spec row.
	for scene_name in ["farm", "fight", "lab"]:
		var spec: Dictionary = StageEdges.skirt_spec(scene_name)
		check("%s skirt spec exists" % scene_name,
			not spec.is_empty())
		var half: Vector2 = spec["half"]
		check("%s half extents positive" % scene_name,
			half.x > 0.0 and half.y > 0.0)
		check("%s fade is a melt, not a wall" % scene_name,
			float(spec["fade"]) >= 4.0)
		var color: Color = spec["color"]
		check("%s skirt color is palette family" % scene_name,
			color == Color(0.30, 0.44, 0.24)
			or color == Color(0.091, 0.171, 0.099)
			or color == Palette.INDIGO_STONE)
	check("bogus scene has no skirt",
		StageEdges.skirt_spec("bogus").is_empty())
	check("farm bank has height to dress",
		float(StageEdges.skirt_spec("farm")["bank_run"]) > 0.0)
	check("lab bank stays flat dais",
		float(StageEdges.skirt_spec("lab")["bank_run"]) == 0.0)

	# Built geometry: skirt ring carries the melt in
	# vertex alpha, bank only where the stage has height.
	var host := Node3D.new()
	var farm_pieces: Array = StageEdges.dress(host, "farm")
	check("farm dress builds bank plus skirt",
		farm_pieces.size() == 2)
	var lab_pieces: Array = StageEdges.dress(host, "lab")
	check("lab dress builds skirt only",
		lab_pieces.size() == 1)
	check("bogus dress builds nothing",
		StageEdges.dress(host, "bogus").is_empty())
	check("null parent dress builds nothing",
		StageEdges.dress(null, "farm").is_empty())
	var skirt := host.get_node_or_null("StageSkirt_farm") \
		as MeshInstance3D
	check("farm skirt node exists", skirt != null)
	if skirt != null:
		var arrays := skirt.mesh.surface_get_arrays(0)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var alphas := {}
		for c in colors:
			alphas[c.a] = true
		check("skirt vertex alpha spans melt",
			alphas.has(1.0) and alphas.has(0.0))
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var max_x := 0.0
		for v in verts:
			max_x = maxf(max_x, absf(v.x))
		var spec: Dictionary = StageEdges.skirt_spec("farm")
		check("skirt reaches past yard edge",
			max_x > float(spec["half"].x) + 8.0)
	host.free()

	# Map fog: begins past the reveal, ends at horizon,
	# palette colored, never washes explored ground.
	check("map fog begins past reveal",
		StageEdges.MAP_FOG_BEGIN >= 16.0)
	check("map fog ends beyond begin",
		StageEdges.MAP_FOG_END > StageEdges.MAP_FOG_BEGIN)
	var env := Environment.new()
	StageEdges.apply_map_fog(env)
	check("map fog enabled depth mode",
		env.fog_enabled
		and env.fog_mode == Environment.FOG_MODE_DEPTH)
	check("map fog color indigo family",
		env.fog_light_color.b > env.fog_light_color.r)

	# 2D fields: gradient present, eats no taps.
	var layer := CanvasLayer.new()
	var field := StageEdges.gradient_field(layer,
		0.0, 0.0, 0.5, 1.0, true)
	check("side field built", field != null)
	check("side field eats no taps",
		field.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	var bottom := StageEdges.bottom_gradient(layer)
	check("bottom gradient built", bottom != null)
	check("bottom gradient rides lower edge",
		bottom.anchor_bottom == 1.0
		and bottom.anchor_top > 0.5)
	layer.free()

	# HUD shadow helper lands the palette shadow.
	var label := Label.new()
	StageEdges.shadow_label(label)
	check("shadow label carries palette shadow",
		label.get_theme_color("font_shadow_color")
		== Palette.TEXT_SHADOW)
	label.free()

	print("RESULT stage_edges passes=", passes,
		" fails=", fails)
	quit(1 if fails > 0 else 0)
