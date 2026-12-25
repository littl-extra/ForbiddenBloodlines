extends SceneTree
## Eyes-on animation slice 3 renders: six starters firing
## their head part at a dummy with projectile, trail and
## impact from the real part_effect table, then six tail
## beats. Frame strips portrait and landscape.
## Usage under xvfb:
## godot --path . --resolution 1280x720 -s tools/anim3_render.gd

const Body = preload("res://src/creature_body.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const Creatures = preload("res://src/creatures.gd")
const Main = preload("res://main.gd")

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/anim3_renders/"


func _mat(color: Color, alpha: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color, alpha)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


func _ball(parent: Node, at: Vector3, radius: float,
		color: Color, alpha: float) -> MeshInstance3D:
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	ball.mesh = sphere
	ball.material_override = _mat(color, alpha)
	ball.position = at
	parent.add_child(ball)
	return ball


func _stage(columns: int, size: Vector2i) -> Dictionary:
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
	plane.size = Vector2(columns * 4.0 + 2.0, rows * 3.6 + 3.0)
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
		var x := (float(col) - float(columns - 1) / 2.0) * 4.0
		var z := (float(row) - float(rows - 1) / 2.0) * 3.6
		var bloodline: String = Bloodlines.WHEEL[i]
		var body := Body.build(
			Creatures.starter(bloodline, Vector2i.ZERO),
			true, "portrait")
		body.position = Vector3(x - 1.35, 0.06, z)
		body.rotation.y = deg_to_rad(-16.0)
		stage.add_child(body)
		var dummy := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.42
		torus.outer_radius = 0.55
		dummy.mesh = torus
		dummy.material_override = _mat(Color(1.0, 0.85, 0.35), 0.9)
		dummy.position = Vector3(x + 1.35, 0.10, z)
		stage.add_child(dummy)
		_ball(stage, dummy.position + Vector3(0, 0.55, 0),
			0.16, Color(0.85, 0.82, 0.75), 0.95)
		var label := Label3D.new()
		label.name = "Label"
		label.position = Vector3(x, 2.35, z)
		label.font_size = 52
		label.pixel_size = 0.0031
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(1.0, 0.94, 0.82)
		label.outline_size = 10
		label.outline_modulate = Color(0.08, 0.06, 0.20)
		stage.add_child(label)
		actors.append({"body": body, "dummy": dummy,
			"label": label, "bloodline": bloodline,
			"from": body.position + Vector3(0.55, 0.95, 0),
			"to": dummy.position + Vector3(0, 0.65, 0)})
	var camera := Camera3D.new()
	var span_x := columns * 4.0
	var span_z := rows * 3.6
	var aspect := float(size.x) / float(size.y)
	var tan_half := tan(deg_to_rad(23.0))
	var dist_w := (span_x * 0.5) / (tan_half * aspect)
	var dist_h := (span_z * 0.55 + 2.6) / (2.0 * tan_half)
	var dist := maxf(dist_w, dist_h) * 1.12 + 0.8
	camera.look_at_from_position(
		Vector3(0, dist * 0.30, dist * 0.95),
		Vector3(0, 0.75, 0), Vector3.UP)
	camera.fov = 46.0
	stage.add_child(camera)
	return {"stage": stage, "actors": actors}


func _fire(stage: Node3D, actor: Dictionary, part: String) -> void:
	var fx: Dictionary = Main.part_effect(part)
	if fx.is_empty():
		return
	var color: Color = fx["color"]
	var dur := float(fx["dur"])
	var lift := float(fx["lift"])
	var from: Vector3 = actor["from"]
	var to: Vector3 = actor["to"]
	if part == "siphon":
		var swap := from
		from = to
		to = swap
	# Trail motes at fixed flight fractions.
	for i in range(int(fx.get("trail", 0))):
		var frac := float(i + 1) / float(int(fx["trail"]) + 1)
		var mote := _ball(stage,
			Main.effect_arc_point(from, to, frac, lift),
			0.07, color, 0.55)
		mote.scale = Vector3.ONE * 0.2
		var pop := stage.create_tween()
		pop.tween_interval(dur * frac)
		pop.tween_property(mote, "scale", Vector3.ONE, 0.06)
		pop.tween_interval(0.35)
		pop.tween_callback(mote.queue_free)
	var ball := _ball(stage, from, 0.17, color, 0.92)
	var flight := stage.create_tween()
	flight.tween_method(
		func(t: float) -> void:
			if is_instance_valid(ball):
				ball.position = Main.effect_arc_point(
					from, to, t, lift),
		0.0, 1.0, dur)
	flight.tween_callback(func() -> void:
		# Impact burst where it lands.
		for i in range(8):
			var mote := _ball(stage, to, 0.08, color, 0.9)
			var angle := TAU * float(i) / 8.0
			var out := to + Vector3(cos(angle) * 0.62,
				0.30 + 0.12 * float(i % 3), sin(angle) * 0.62)
			var fly := stage.create_tween()
			fly.set_parallel(true)
			fly.tween_property(mote, "position", out, 0.36)
			fly.tween_property(mote, "scale",
				Vector3.ONE * 0.25, 0.36)
			fly.chain().tween_callback(mote.queue_free))
	flight.tween_interval(0.12)
	flight.tween_callback(ball.queue_free)


func _init() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	for entry in [["landscape", Vector2i(1280, 720), 3],
			["portrait", Vector2i(720, 1280), 2]]:
		var orientation := String(entry[0])
		var size: Vector2i = entry[1]
		for beat in ["head", "tail"]:
			root.size = size
			var built := _stage(int(entry[2]), size)
			var stage: Node3D = built["stage"]
			var actors: Array = built["actors"]
			root.add_child(stage)
			root.size = size
			for i in range(10):
				await process_frame
			for actor in actors:
				var bloodline := String(actor["bloodline"])
				var part := String(
					Bloodlines.OWN_PARTS[bloodline][beat])
				(actor["label"] as Label3D).text = \
					Bloodlines.display_name(part)
				if beat == "head":
					actor["body"].call("play_attack", part)
				else:
					actor["body"].call("play_tail", part,
						Vector3(2.7, 0, 0.4))
				_fire(stage, actor, part)
			var shots := [0.06, 0.20, 0.36, 0.58]
			var elapsed := 0.0
			var shot_idx := 0
			while shot_idx < shots.size():
				await process_frame
				elapsed += 1.0 / 60.0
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
	print("ANIM3_RENDER_DONE")
	quit(0)
