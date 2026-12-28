extends SceneTree
## Look genome body render (TODO 7): both parents beside
## both meal orders of the real fuse, so posture, skin coat,
## ear graft and tail tip read against their sources.
## Usage under xvfb:
## godot --path . --resolution 1280x720 \
##   -s tools/genomebody_render.gd

const Body = preload("res://src/creature_body.gd")
const Creatures = preload("res://src/creatures.gd")
const Fusion = preload("res://src/fusion.gd")

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/genomebody_renders/"


func _child(meal: String, a: Dictionary,
		b: Dictionary) -> Dictionary:
	var preview := Fusion.preview(a, b, {
		"meal": meal, "roster_size": 4,
		"inventory": {meal: 1}})
	print("PREVIEW ", meal, " ok=", preview.get("ok"),
		" look=", preview.get("child", {}).get("look", {}))
	return preview.get("child", {})


func _items() -> Array:
	var kiln = Creatures.starter("kiln", Vector2i.ZERO,
		"render_kiln")
	var briar = Creatures.starter("briar", Vector2i.ZERO,
		"render_briar")
	kiln["bond"] = 3
	briar["bond"] = 3
	return [
		["Ember Pup parent", kiln],
		["Thorn Hare parent", briar],
		["Kiln meal child", _child(
			"ember_pepper_skewer", kiln, briar)],
		["Briar meal child", _child(
			"turnip_stew", kiln, briar)],
	]


func _stage(items: Array, columns: int,
		size: Vector2i) -> Node3D:
	var stage := Node3D.new()
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.10, 0.09, 0.24)
	environment.ambient_light_source = \
		Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.42, 0.40, 0.72)
	environment.ambient_light_energy = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = environment
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 1.35
	sun.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var rows := int(ceil(float(items.size()) / float(columns)))
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(columns * 2.1 + 2.0,
		rows * 2.5 + 3.0)
	ground.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.16, 0.14, 0.34)
	ground_mat.roughness = 0.95
	ground.material_override = ground_mat
	ground.position = Vector3(0, -0.02, 0)
	stage.add_child(ground)
	for i in range(items.size()):
		var col := i % columns
		var row := i / columns
		var x := (float(col) - float(columns - 1) / 2.0) * 2.1
		var z := (float(row) - float(rows - 1) / 2.0) \
			* (3.6 if size.y > size.x else 2.5)
		var body := Body.build(items[i][1], true, "portrait")
		body.position = Vector3(x, 0.06, z)
		body.rotation.y = deg_to_rad(-52.0)
		stage.add_child(body)
		var label := Label3D.new()
		label.text = String(items[i][0])
		label.position = Vector3(x, 2.15, z)
		label.font_size = 56
		label.pixel_size = 0.0031
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(1.0, 0.94, 0.82)
		label.outline_size = 10
		label.outline_modulate = Color(0.08, 0.06, 0.20)
		stage.add_child(label)
	var camera := Camera3D.new()
	var aspect := float(size.x) / float(size.y)
	var tan_half := tan(deg_to_rad(23.0))
	var dist_w := (columns * 2.1 * 0.5) / (tan_half * aspect)
	var dist_h := (rows * 2.5 * 0.55 + 2.4) / (2.0 * tan_half)
	var dist := maxf(dist_w, dist_h) * 1.08 + 1.2
	camera.look_at_from_position(
		Vector3(0, dist * 0.38, dist * 0.94),
		Vector3(0, 0.75, 0), Vector3.UP)
	camera.fov = 46.0
	stage.add_child(camera)
	return stage


func _init() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var items := _items()
	for entry in [["landscape", Vector2i(1280, 720), 4],
			["portrait", Vector2i(720, 1280), 2]]:
		var size: Vector2i = entry[1]
		root.size = size
		var stage := _stage(items, int(entry[2]), size)
		root.add_child(stage)
		root.size = size
		for i in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var path := OUT_DIR + "genomebody_%s.png" % entry[0]
		img.save_png(path)
		print("SHOT ", path, " ", img.get_width(), "x",
			img.get_height())
		root.remove_child(stage)
		stage.queue_free()
		await process_frame
		await process_frame
	print("GENOMEBODY_RENDER_DONE")
	quit(0)
