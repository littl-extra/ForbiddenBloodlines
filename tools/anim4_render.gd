extends SceneTree
## Eyes-on animation slice 4 renders: hit reactions per
## bloodline, persistent status tells, trait beats, and the
## ceremony beats (poise stress and crack, capture struggle,
## victory, KO, Keep heart). Frame strips portrait and
## landscape. Usage under xvfb:
## godot --path . --resolution 1280x720 -s tools/anim4_render.gd

const Body = preload("res://src/creature_body.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const Creatures = preload("res://src/creatures.gd")

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/anim4_renders/"


func _stage(columns: int, size: Vector2i,
		creatures: Array) -> Dictionary:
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
	plane.size = Vector2(columns * 2.9 + 2.0, rows * 3.6 + 3.0)
	ground.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.16, 0.14, 0.34)
	ground_mat.roughness = 0.95
	ground.material_override = ground_mat
	ground.position = Vector3(0, -0.02, 0)
	stage.add_child(ground)
	var actors: Array = []
	for i in range(6):
		var col := i % columns
		var row := i / columns
		var x := (float(col) - float(columns - 1) / 2.0) * 2.9
		var z := (float(row) - float(rows - 1) / 2.0) * 3.6
		var body := Body.build(creatures[i], true, "portrait")
		body.position = Vector3(x, 0.06, z)
		body.rotation.y = deg_to_rad(-18.0)
		stage.add_child(body)
		var label := Label3D.new()
		label.name = "Label"
		label.position = Vector3(x, 2.45, z)
		label.font_size = 52
		label.pixel_size = 0.0026
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(1.0, 0.94, 0.82)
		label.outline_size = 10
		label.outline_modulate = Color(0.08, 0.06, 0.20)
		stage.add_child(label)
		actors.append({"body": body, "label": label})
	var camera := Camera3D.new()
	var span_x := columns * 2.9
	var span_z := rows * 3.6
	var aspect := float(size.x) / float(size.y)
	var tan_half := tan(deg_to_rad(23.0))
	var dist_w := (span_x * 0.5) / (tan_half * aspect)
	var dist_h := (span_z * 0.55 + 2.6) / (2.0 * tan_half)
	var dist := maxf(dist_w, dist_h) * 0.98 + 0.4
	if aspect < 1.0:
		dist *= 1.32
	camera.look_at_from_position(
		Vector3(0, dist * 0.30, dist * 0.95),
		Vector3(0, 0.75, 0), Vector3.UP)
	camera.fov = 46.0
	stage.add_child(camera)
	return {"stage": stage, "actors": actors}


func _creatures(traits: Array = []) -> Array:
	var out: Array = []
	for i in range(6):
		var bloodline: String = Bloodlines.WHEEL[i]
		var creature := Creatures.starter(bloodline, Vector2i.ZERO)
		if traits.size() == 6:
			creature["trait"] = traits[i]
		out.append(creature)
	return out


func _setup(beat: String, actors: Array) -> void:
	var labels := []
	match beat:
		"reactions":
			labels = ["Kiln hit", "Briar hit", "Shell hit",
				"Fang hit", "Gale hit", "Mire hit"]
			for actor in actors:
				actor["body"].call("play_hit", false)
		"status":
			labels = ["Mark + Keep", "Hold + Shield",
				"Smoke cloud", "Burn", "Poison x3",
				"Slow + Root"]
			Body.apply_status_tells(actors[0]["body"],
				{"mark": 2}, false)
			Body.apply_keep_tell(actors[0]["body"], true)
			Body.apply_status_tells(actors[1]["body"],
				{"hold": 1}, false)
			Body.apply_state_tells(actors[1]["body"], 0, 16, 0)
			actors[1]["body"].call("play_hold")
			Body.apply_status_tells(actors[2]["body"],
				{"smoke_veil": 2}, false)
			Body.apply_status_tells(actors[3]["body"],
				{"burn": 2}, false)
			Body.apply_status_tells(actors[4]["body"],
				{"poison": {"stacks": 3, "turns": 3}}, false)
			Body.apply_state_tells(actors[4]["body"], 0, 0, 3)
			Body.apply_status_tells(actors[5]["body"],
				{"slow": 2, "root": 2}, false)
		"traits":
			labels = ["Quickblood", "Stonebelly", "Longstride",
				"Far Voice", "Green Thumb", "Tireless"]
		"ceremony":
			labels = ["Poise 95%", "Poise crack",
				"Capture struggle", "Victory", "KO sleep",
				"Stun + Keep"]
			actors[0]["body"].call("set_poise_stress", 0.95)
			Body.apply_poise_tell(actors[0]["body"], 19.0, 20.0,
				false)
			actors[1]["body"].call("play_poise_break")
			actors[1]["body"].call("set_state", "stun")
			Body.apply_status_tells(actors[1]["body"], {}, true)
			actors[2]["body"].call("play_capture_struggle")
			actors[3]["body"].call("play_victory_hop", 0.0)
			actors[4]["body"].call("set_state", "ko")
			actors[5]["body"].call("set_state", "stun")
			Body.apply_status_tells(actors[5]["body"], {}, true)
			Body.apply_keep_tell(actors[5]["body"], true)
	for i in range(6):
		(actors[i]["label"] as Label3D).text = labels[i]


func _init() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var trait_ids := ["quickblood", "stonebelly", "longstride",
		"far_voice", "green_thumb", "tireless"]
	for entry in [["landscape", Vector2i(1280, 720), 3],
			["portrait", Vector2i(720, 1280), 2]]:
		var orientation := String(entry[0])
		var size: Vector2i = entry[1]
		for beat in ["reactions", "status", "traits", "ceremony"]:
			root.size = size
			var creatures := _creatures(
				trait_ids if beat == "traits" else [])
			var built := _stage(int(entry[2]), size, creatures)
			var stage: Node3D = built["stage"]
			var actors: Array = built["actors"]
			root.add_child(stage)
			root.size = size
			for i in range(10):
				await process_frame
			_setup(beat, actors)
			var shots := [0.05, 0.16, 0.34, 0.70]
			if beat == "traits":
				shots = [0.30, 1.10, 1.90, 2.70]
			elif beat == "ceremony":
				shots = [0.20, 0.65, 1.15, 1.70]
			elif beat == "status":
				shots = [0.10, 0.55, 1.05, 1.60]
			var start_ms := Time.get_ticks_msec()
			var shot_idx := 0
			while shot_idx < shots.size():
				await process_frame
				var elapsed := float(
					Time.get_ticks_msec() - start_ms) / 1000.0
				if elapsed >= float(shots[shot_idx]):
					await RenderingServer.frame_post_draw
					var img := root.get_texture().get_image()
					var path := OUT_DIR + "%s_%s_f%d.png" % [
						beat, orientation, shot_idx]
					img.save_png(path)
					print("SHOT ", path, " ", img.get_width(),
						"x", img.get_height())
					shot_idx += 1
			root.remove_child(stage)
			stage.queue_free()
			await process_frame
			await process_frame
	print("ANIM4_RENDER_DONE")
	quit(0)
