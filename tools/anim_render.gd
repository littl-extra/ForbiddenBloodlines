extends SceneTree
## Eyes-on animation renders: six starters idling in their
## bloodline signatures and travelling in their limb gaits,
## frame strips over time, portrait and landscape.
## Usage under xvfb:
## godot --path . --resolution 1280x720 -s tools/anim_render.gd

const Body = preload("res://src/creature_body.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const Creatures = preload("res://src/creatures.gd")

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/anim_renders/"
const NAMES := ["Kiln", "Briar", "Shell", "Fang", "Gale", "Mire"]


func _stage(columns: int, size: Vector2i, labels: bool,
		gait_floor: float) -> Node3D:
	var stage := Node3D.new()
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.10, 0.09, 0.24)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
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
	var rows := int(ceil(6.0 / float(columns)))
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(columns * 2.1 + 2.0, rows * 2.5 + 3.0)
	ground.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.16, 0.14, 0.34)
	ground_mat.roughness = 0.95
	ground.material_override = ground_mat
	ground.position = Vector3(0, -0.02, 0)
	stage.add_child(ground)
	for i in range(6):
		var col := i % columns
		var row := i / columns
		var x := (float(col) - float(columns - 1) / 2.0) * 2.1
		var z := (float(row) - float(rows - 1) / 2.0) * 2.5
		var disc := MeshInstance3D.new()
		var disc_mesh := CylinderMesh.new()
		disc_mesh.top_radius = 0.9
		disc_mesh.bottom_radius = 0.95
		disc_mesh.height = 0.08
		disc.mesh = disc_mesh
		var disc_mat := StandardMaterial3D.new()
		disc_mat.albedo_color = Color(0.24, 0.20, 0.46)
		disc_mat.roughness = 0.8
		disc.material_override = disc_mat
		disc.position = Vector3(x, 0.02, z)
		stage.add_child(disc)
		var body := Body.build(
			Creatures.starter(Bloodlines.WHEEL[i], Vector2i.ZERO),
			true, "portrait")
		body.set("gait_floor", gait_floor)
		body.position = Vector3(x, 0.06, z)
		body.rotation.y = deg_to_rad(-52.0)
		stage.add_child(body)
		if labels:
			var label := Label3D.new()
			label.text = NAMES[i]
			label.position = Vector3(x, 2.15, z)
			label.font_size = 56
			label.pixel_size = 0.0031
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.modulate = Color(1.0, 0.94, 0.82)
			label.outline_size = 10
			label.outline_modulate = Color(0.08, 0.06, 0.20)
			stage.add_child(label)
	var camera := Camera3D.new()
	var span_x := columns * 2.1
	var span_z := rows * 2.5
	var aspect := float(size.x) / float(size.y)
	var tan_half := tan(deg_to_rad(23.0))
	var dist_w := (span_x * 0.5) / (tan_half * aspect)
	var dist_h := (span_z * 0.55 + 2.4) / (2.0 * tan_half)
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
	var plan: Array = []
	for mode in [["idle", 0.0], ["gait", 1.0]]:
		plan.append([mode[0], "landscape", Vector2i(1280, 720), 6, true, mode[1]])
		plan.append([mode[0], "portrait", Vector2i(720, 1280), 3, true, mode[1]])
	plan.append(["idle_nolabel", "landscape", Vector2i(1280, 720), 6, false, 0.0])
	plan.append(["gait_nolabel", "landscape", Vector2i(1280, 720), 6, false, 1.0])
	var only := OS.get_cmdline_user_args()
	for entry in plan:
		if not only.is_empty() and not String(entry[0]).begins_with(only[0]):
			continue
		var shot_name := String(entry[0])
		var orientation := String(entry[1])
		var size: Vector2i = entry[2]
		root.size = size
		var stage := _stage(int(entry[3]), size, bool(entry[4]),
			float(entry[5]))
		root.add_child(stage)
		root.size = size
		# Frame strip: four moments across the cycle.
		for frame in range(4):
			for i in range(22 if frame > 0 else 12):
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var path := OUT_DIR + "%s_%s_f%d.png" % [
				shot_name, orientation, frame]
			img.save_png(path)
			print("SHOT ", path, " ", img.get_width(), "x",
				img.get_height())
		root.remove_child(stage)
		stage.queue_free()
		await process_frame
		await process_frame
	print("ANIM_RENDER_DONE")
	quit(0)
