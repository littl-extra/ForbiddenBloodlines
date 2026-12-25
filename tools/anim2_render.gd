extends SceneTree
## Eyes-on animation slice 2 renders: six starters making a
## timed two-hex move in their own limbs cadence, departure
## splat behind, landing splat ahead, frame strips portrait
## and landscape. Usage under xvfb:
## godot --path . --resolution 1280x720 -s tools/anim2_render.gd

const Body = preload("res://src/creature_body.gd")
const Rig = preload("res://src/creature_rig.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const Creatures = preload("res://src/creatures.gd")
const FX = preload("res://addons/fx/fx.gd")

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/anim2_renders/"
const NAMES := ["Kiln hop", "Briar stride", "Shell burrow",
	"Fang pounce", "Gale wings", "Mire slither"]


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
	plane.size = Vector2(columns * 3.0 + 2.0, rows * 3.0 + 3.0)
	ground.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.16, 0.14, 0.34)
	ground_mat.roughness = 0.95
	ground.material_override = ground_mat
	ground.position = Vector3(0, -0.02, 0)
	stage.add_child(ground)
	var movers: Array = []
	for i in range(6):
		var col := i % columns
		var row := i / columns
		var x := (float(col) - float(columns - 1) / 2.0) * 3.0
		var z := (float(row) - float(rows - 1) / 2.0) * 3.0
		var bloodline: String = Bloodlines.WHEEL[i]
		var limbs := String(Bloodlines.OWN_PARTS[bloodline]["limbs"])
		var body := Body.build(
			Creatures.starter(bloodline, Vector2i.ZERO),
			true, "portrait")
		var from := Vector3(x - 0.97, 0.06, z)
		var to := Vector3(x + 0.97, 0.06, z)
		body.position = from
		body.rotation.y = deg_to_rad(-18.0)
		stage.add_child(body)
		var label := Label3D.new()
		label.text = NAMES[i]
		label.position = Vector3(x, 2.2, z)
		label.font_size = 52
		label.pixel_size = 0.0031
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(1.0, 0.94, 0.82)
		label.outline_size = 10
		label.outline_modulate = Color(0.08, 0.06, 0.20)
		stage.add_child(label)
		movers.append({"body": body, "from": from, "to": to,
			"bloodline": bloodline, "limbs": limbs,
			"dur": Rig.move_duration(limbs, from.distance_to(to)),
			"landed": false})
	var camera := Camera3D.new()
	var span_x := columns * 3.0
	var span_z := rows * 3.0
	var aspect := float(size.x) / float(size.y)
	var tan_half := tan(deg_to_rad(23.0))
	var dist_w := (span_x * 0.5) / (tan_half * aspect)
	var dist_h := (span_z * 0.55 + 2.4) / (2.0 * tan_half)
	var dist := maxf(dist_w, dist_h) * 0.92 + 0.6
	camera.look_at_from_position(
		Vector3(0, dist * 0.38, dist * 0.94),
		Vector3(0, 0.75, 0), Vector3.UP)
	camera.fov = 46.0
	stage.add_child(camera)
	return {"stage": stage, "movers": movers}


func _init() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	for entry in [["landscape", Vector2i(1280, 720), 3],
			["portrait", Vector2i(720, 1280), 3]]:
		var orientation := String(entry[0])
		var size: Vector2i = entry[1]
		root.size = size
		var built := _stage(int(entry[2]), size)
		var stage: Node3D = built["stage"]
		var movers: Array = built["movers"]
		root.add_child(stage)
		root.size = size
		for i in range(10):
			await process_frame
		# Departure splats, then the timed move runs.
		for mv in movers:
			var style := Rig.splat_style(mv["bloodline"],
				false, mv["limbs"])
			FX.splat(stage, mv["from"], style["color"],
				float(style["radius"]))
			FX.burst(stage, mv["from"] + Vector3(0, 0.12, 0),
				style["color"], int(style["count"]))
		var elapsed := 0.0
		var shots := [0.02, 0.20, 0.38, 0.56, 0.85]
		var shot_idx := 0
		while shot_idx < shots.size():
			await process_frame
			elapsed += 1.0 / 60.0
			for mv in movers:
				var body: Node3D = mv["body"]
				var k := clampf(elapsed / float(mv["dur"]), 0.0, 1.0)
				body.position = (mv["from"] as Vector3).lerp(
					mv["to"], Rig.move_ease(k))
				if k >= 1.0 and not bool(mv["landed"]):
					mv["landed"] = true
					var style := Rig.splat_style(mv["bloodline"],
						true, mv["limbs"])
					FX.splat(stage, mv["to"], style["color"],
						float(style["radius"]))
					FX.burst(stage,
						mv["to"] + Vector3(0, 0.12, 0),
						style["color"], int(style["count"]))
			if elapsed >= float(shots[shot_idx]):
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				var path := OUT_DIR + "move_%s_f%d.png" % [
					orientation, shot_idx]
				img.save_png(path)
				print("SHOT ", path, " ", img.get_width(),
					"x", img.get_height())
				shot_idx += 1
		root.remove_child(stage)
		stage.queue_free()
		await process_frame
		await process_frame
	print("ANIM2_RENDER_DONE")
	quit(0)
