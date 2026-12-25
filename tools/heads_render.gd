extends SceneTree
## Eyes-on head silhouette renders: six pure heads, six
## foreign heads on one Shell body, six forbidden crowns on
## six different heads, six starters. Portrait and landscape.
## Usage under xvfb:
## godot --path . --resolution 1280x720 -s tools/heads_render.gd

const Body = preload("res://src/creature_body.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const Creatures = preload("res://src/creatures.gd")

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/heads_renders/"
const HEAD_IDS := ["ember_lob", "vine_lash", "ram", "rend",
	"arc_beak", "bile_spit"]
const HEAD_NAMES := ["Kiln Ember Lob", "Briar Vine Lash",
	"Shell Ram", "Fang Rend", "Gale Arc Beak", "Mire Bile Spit"]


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


func _visible_meshes(node: Node, parent_visible: bool = true) -> int:
	var here := parent_visible
	if node is Node3D:
		here = here and (node as Node3D).visible
	var total := 1 if here and node is MeshInstance3D else 0
	for child in node.get_children():
		total += _visible_meshes(child, here)
	return total


func _shots() -> Dictionary:
	var heads: Array = []
	for i in range(Bloodlines.WHEEL.size()):
		var bloodline: String = Bloodlines.WHEEL[i]
		heads.append([HEAD_NAMES[i],
			Creatures.starter(bloodline, Vector2i.ZERO)])
	var chimera: Array = []
	for i in range(HEAD_IDS.size()):
		var parts: Dictionary = Bloodlines.OWN_PARTS["shell"].duplicate()
		parts["head"] = HEAD_IDS[i]
		var second: String = Bloodlines.WHEEL[i]
		chimera.append([HEAD_NAMES[i] + " on Shell",
			_creature("ch" + str(i), "shell",
				"" if second == "shell" else second,
				"Pebble Goat", parts)])
	# Forbidden crown seated on every head shape: pair each
	# head with a forbidden dominant/second combination.
	var crown_pairs := [["fang", "kiln"], ["gale", "briar"],
		["mire", "shell"], ["kiln", "fang"], ["briar", "gale"],
		["shell", "mire"]]
	var crown_species := ["Dusk Cat", "Squall Jay", "Bog Toad",
		"Ember Pup", "Thorn Hare", "Pebble Goat"]
	var crowns: Array = []
	for i in range(HEAD_IDS.size()):
		var dominant: String = crown_pairs[i][0]
		var parts: Dictionary = \
			Bloodlines.OWN_PARTS[dominant].duplicate()
		parts["head"] = HEAD_IDS[i]
		crowns.append([HEAD_NAMES[i] + " crowned",
			_creature("cr" + str(i), dominant, crown_pairs[i][1],
				crown_species[i], parts)])
	return {"heads": heads, "chimera_heads": chimera,
		"crowns": crowns, "starters": heads}


func _stage(items: Array, columns: int, size: Vector2i,
		labels: bool) -> Node3D:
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
	var rows := int(ceil(float(items.size()) / float(columns)))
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
	for i in range(items.size()):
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
		var body := Body.build(items[i][1], true, "portrait")
		print("MESHES ", items[i][0], " ", _visible_meshes(body))
		body.position = Vector3(x, 0.06, z)
		body.rotation.y = deg_to_rad(-52.0)
		stage.add_child(body)
		if labels:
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
	var shots := _shots()
	var plan: Array = []
	for shot_name in ["heads", "chimera_heads", "crowns",
			"starters"]:
		plan.append([shot_name, "landscape", Vector2i(1280, 720), 6, true])
		plan.append([shot_name, "portrait", Vector2i(720, 1280), 3, true])
	plan.append(["heads_nolabel", "landscape", Vector2i(1280, 720), 6, false])
	plan.append(["heads_nolabel", "portrait", Vector2i(720, 1280), 3, false])
	for entry in plan:
		var shot_name := String(entry[0])
		var orientation := String(entry[1])
		var size: Vector2i = entry[2]
		var columns := int(entry[3])
		var labels := bool(entry[4])
		var items: Array = shots["heads" if shot_name == "heads_nolabel" else shot_name]
		root.size = size
		var stage := _stage(items, columns, size, labels)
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
	print("HEADS_RENDER_DONE")
	quit(0)
