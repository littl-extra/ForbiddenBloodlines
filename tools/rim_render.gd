extends SceneTree
## Eyes-on rim renders: six starters, all 18 species in
## bloodline-pair rows, chimera examples including forbidden
## fang+kiln, on an indigo stage with warm sun and labels.
## Usage under xvfb:
## godot --path . --resolution 720x1280 -s tools/skins_render.gd
## Shots land in ../../rim_renders/ beside the staging tree,
## portrait and landscape contact sheets plus individual rows.

const Body = preload("res://src/creature_body.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const Creatures = preload("res://src/creatures.gd")

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/rim_renders/"


func _creature(id: String, dominant: String, second: String,
		species: String, parts: Dictionary) -> Dictionary:
	var c := {"id": id, "name": species, "species": species,
		"tier": 2, "dominant": dominant, "second": second,
		"parts": parts, "trait": ""}
	if second != "":
		c["look"] = {"pattern": second, "pattern_ratio": 0.34,
			"iris": second, "forbidden_vein": bool(
				Bloodlines.signature_for(dominant, second)
				.get("forbidden", false))}
	return c


func _species_creature(bloodline: String, species: String) -> Dictionary:
	return _creature("sp_" + species, bloodline, "", species,
		Bloodlines.OWN_PARTS[bloodline].duplicate())


func _shots() -> Dictionary:
	var starters: Array = []
	for bloodline in Bloodlines.WHEEL:
		starters.append([String(Creatures.WILD_NAMES[bloodline]),
			Creatures.starter(bloodline, Vector2i.ZERO)])
	var rows := {}
	var pairs := [["kiln", "briar"], ["shell", "fang"],
		["gale", "mire"]]
	var all_species: Array = []
	for pair in pairs:
		var row: Array = []
		for bloodline in pair:
			for entry in Creatures.SPECIES[bloodline]:
				var item := [String(entry["name"]),
					_species_creature(bloodline,
						String(entry["name"]))]
				row.append(item)
				all_species.append(item)
		rows["row_" + pair[0] + "_" + pair[1]] = row
	var chimeras: Array = [
		["Forbidden Fang+Kiln", _creature("c1", "fang", "kiln",
			"Dusk Cat", {"head": "rend", "limbs": "blast_hop",
			"hide": "char_skin", "tail": "mark"})],
		["Forbidden Briar+Gale", _creature("c2", "briar", "gale",
			"Thorn Hare", {"head": "vine_lash", "limbs": "wings",
			"hide": "slipstream", "tail": "pollen_puff"})],
		["Forbidden Mire+Shell", _creature("c3", "mire", "shell",
			"Bog Toad", {"head": "bile_spit", "limbs": "burrow",
			"hide": "plating", "tail": "siphon"})],
		["Kiln+Gale", _creature("c4", "kiln", "gale",
			"Ember Pup", {"head": "ember_lob", "limbs": "wings",
			"hide": "slipstream", "tail": "tailwind"})],
		["Apex Kiln+Kiln", _creature("c5", "kiln", "kiln",
			"Ember Pup", Bloodlines.OWN_PARTS["kiln"].duplicate())],
		["Mire+Fang Slither", _creature("c6", "mire", "fang",
			"Silt Eel", {"head": "bile_spit", "limbs": "slither",
			"hide": "blood_scent", "tail": "mark"})],
	]
	var shots := {"starters": starters, "species_all": all_species,
		"chimeras": chimeras}
	for row_name in rows:
		shots[row_name] = rows[row_name]
	return shots


var _bright := false


func _stage(items: Array, columns: int, size: Vector2i) -> Node3D:
	var stage := Node3D.new()
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.98, 0.80, 0.62) if _bright else Color(0.10, 0.09, 0.24)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.42, 0.40, 0.72)
	environment.ambient_light_energy = 0.85 if _bright else 0.55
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
	plane.size = Vector2(columns * 2.3 + 2.0, rows * 2.6 + 3.0)
	ground.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.55, 0.62, 0.38) if _bright else Color(0.16, 0.14, 0.34)
	ground_mat.roughness = 0.95
	ground.material_override = ground_mat
	ground.position = Vector3(0, -0.02, 0)
	stage.add_child(ground)
	for i in range(items.size()):
		var col := i % columns
		var row := i / columns
		var x := (float(col) - float(columns - 1) / 2.0) * 2.3
		var z := (float(row) - float(rows - 1) / 2.0) * 2.6
		var disc := MeshInstance3D.new()
		var disc_mesh := CylinderMesh.new()
		disc_mesh.top_radius = 0.95
		disc_mesh.bottom_radius = 1.0
		disc_mesh.height = 0.08
		disc.mesh = disc_mesh
		var disc_mat := StandardMaterial3D.new()
		disc_mat.albedo_color = Color(0.72, 0.66, 0.50) if _bright else Color(0.24, 0.20, 0.46)
		disc_mat.roughness = 0.8
		disc.material_override = disc_mat
		disc.position = Vector3(x, 0.02, z)
		stage.add_child(disc)
		var body := Body.build(items[i][1], true, "portrait")
		body.position = Vector3(x, 0.06, z)
		body.rotation.y = deg_to_rad(-52.0)
		stage.add_child(body)
		var label := Label3D.new()
		label.text = String(items[i][0])
		label.position = Vector3(x, 2.05, z)
		label.font_size = 64
		label.pixel_size = 0.0031
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(1.0, 0.94, 0.82)
		label.outline_size = 10
		label.outline_modulate = Color(0.08, 0.06, 0.20)
		stage.add_child(label)
	var camera := Camera3D.new()
	var span_x := columns * 2.3
	var span_z := rows * 2.6
	var aspect := float(size.x) / float(size.y)
	var tan_half := tan(deg_to_rad(23.0))
	var dist_w := (span_x * 0.5) / (tan_half * aspect)
	var dist_h := (span_z * 0.55 + 2.4) / (2.0 * tan_half)
	var dist := maxf(dist_w, dist_h) * 1.12 + 1.5
	camera.look_at_from_position(
		Vector3(0, dist * 0.40, dist * 0.94),
		Vector3(0, 0.7, 0), Vector3.UP)
	camera.fov = 46.0
	stage.add_child(camera)
	return stage


func _init() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var shots := _shots()
	var plan: Array = []
	for shot_name in ["starters", "chimeras"]:
		for plate in ["dark", "bright"]:
			plan.append([shot_name + "_" + plate, shot_name, plate,
				"portrait", Vector2i(720, 1280), 3])
			plan.append([shot_name + "_" + plate, shot_name, plate,
				"landscape", Vector2i(1280, 720), 6])
	for entry in plan:
		var shot_name := String(entry[0])
		_bright = String(entry[2]) == "bright"
		var orientation := String(entry[3])
		var size: Vector2i = entry[4]
		var columns := int(entry[5])
		root.size = size
		var stage := _stage(shots[String(entry[1])], columns, size)
		root.add_child(stage)
		root.size = size
		for i in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var path := OUT_DIR + "%s_%s.png" % [shot_name, orientation]
		img.save_png(path)
		print("SHOT ", path, " ", img.get_width(), "x",
			img.get_height())
		root.remove_child(stage)
		stage.queue_free()
		await process_frame
		await process_frame
	# Frame cost truth: extra pass per rim material mesh.
	var probe := Body.build(Creatures.starter("kiln", Vector2i.ZERO), true)
	var meshes := 0
	var passes := 0
	for node in probe.find_children("*", "MeshInstance3D", true, false):
		meshes += 1
		var m := (node as MeshInstance3D).material_override as StandardMaterial3D
		if m != null and m.next_pass != null:
			passes += 1
	print("RIM_COST starter meshes=", meshes, " rim_pass_meshes=", passes)
	print("RIM_RENDER_DONE")
	quit(0)
