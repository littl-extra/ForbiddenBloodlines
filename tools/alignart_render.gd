extends SceneTree
## Alignment art render walk, one shot per run.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/alignart_render.gd -- avatar_portrait
## Labels: avatar, structures, farm, map, each with
## _portrait or _landscape. Avatar shot holds walk,
## fight, and net poses beside one creature so scale
## reads against the real body it stands with.

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/alignart_renders/"
const Avatar = preload("res://src/player_avatar.gd")
const Structures = preload("res://src/map_structures.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const Palette = preload("res://src/palette.gd")


func _init() -> void:
	_run()


func _stage() -> Node3D:
	var stage := Node3D.new()
	root.add_child(stage)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	Palette.apply_light("fight", sun, environment)
	env.environment = environment
	stage.add_child(env)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Palette.MEADOW_DEEP
	ground.material_override = mat
	stage.add_child(ground)
	return stage


func _camera(stage: Node3D, pos: Vector3,
		look: Vector3) -> void:
	# Pitch by hand: look_at before the tree settles
	# leaves the camera level and the subject cropped
	# at the frame foot.
	var cam := Camera3D.new()
	cam.position = pos
	var flat := Vector2(look.x - pos.x, look.z - pos.z)
	cam.rotation_degrees = Vector3(
		-rad_to_deg(atan2(pos.y - look.y, flat.length())),
		rad_to_deg(atan2(-flat.x, -flat.y)), 0)
	stage.add_child(cam)
	cam.current = true


func _avatar_shot(landscape: bool) -> void:
	var stage := _stage()
	var poses := ["walk", "fight", "net"]
	for i in range(poses.size()):
		var body: Node3D = Avatar.build("fight")
		body.position = Vector3(-2.1 + 2.1 * float(i), 0, 0)
		body.rotation.y = -0.5
		stage.add_child(body)
		body.set_pose(poses[i])
		body.set_process(false)
	# One creature at fight scale between walk and
	# fight poses: the scale truth the avatar answers.
	var creature := CreatureBody.build({
		"id": "render_kiln", "name": "Ember",
		"dominant": "kiln", "second": "", "parts": {}})
	creature.scale = Vector3.ONE * 0.85
	creature.position = Vector3(-1.05, 0, 1.15)
	creature.rotation.y = 2.6
	stage.add_child(creature)
	var creature2 := CreatureBody.build({
		"id": "render_briar", "name": "Thorn",
		"dominant": "briar", "second": "", "parts": {}})
	creature2.scale = Vector3.ONE * 0.85
	creature2.position = Vector3(1.15, 0, 1.15)
	creature2.rotation.y = 2.9
	stage.add_child(creature2)
	if landscape:
		_camera(stage, Vector3(0, 2.0, 5.6),
			Vector3(0, 0.8, 0))
	else:
		_camera(stage, Vector3(0, 2.6, 7.0),
			Vector3(0, 0.75, 0))


func _structures_shot(landscape: bool) -> void:
	var stage := _stage()
	# Two rows: places top, threats and finds bottom.
	# Claimed gold on homestead and sawmill, raided
	# rose on the stronghold, spire locked dim.
	var rows := [
		["homestead", "farmstead", "sawmill", "mine"],
		["den", "stronghold", "spire", "cache"],
	]
	for r in range(rows.size()):
		for i in range(rows[r].size()):
			var kind: String = rows[r][i]
			var at := Vector3(-3.3 + 2.2 * float(i), 0,
				-1.6 + 3.0 * float(r))
			var hex := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.58
			mesh.bottom_radius = 0.58
			mesh.height = 0.30
			mesh.radial_segments = 6
			hex.mesh = mesh
			hex.position = at + Vector3(0, -0.15, 0)
			hex.scale = Vector3.ONE * 1.55
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Palette.MEADOW
			hex.material_override = mat
			stage.add_child(hex)
			var holder := Node3D.new()
			holder.scale = Vector3.ONE * 1.55
			stage.add_child(holder)
			Structures.build(holder, kind, at / 1.55,
				kind in ["homestead", "sawmill"],
				kind == "stronghold", false)
	# Fog honesty strip: unexplored hexes wear the fog
	# cap and nothing else, no silhouette leaks.
	for i in range(4):
		var at := Vector3(-3.3 + 2.2 * float(i), 0, 3.6)
		var cap := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.58
		mesh.bottom_radius = 0.58
		mesh.height = 0.10
		mesh.radial_segments = 6
		cap.mesh = mesh
		cap.position = at + Vector3(0, 0.10, 0)
		cap.scale = Vector3.ONE * 1.55
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Palette.FOG_INDIGO
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cap.material_override = mat
		stage.add_child(cap)
	if landscape:
		_camera(stage, Vector3(0, 8.2, 11.4),
			Vector3(0, 0, 0.9))
	else:
		_camera(stage, Vector3(0, 10.6, 13.8),
			Vector3(0, 0, 0.9))


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := "avatar_portrait"
	if args.size() > 0:
		label = String(args[0])
	var landscape := label.ends_with("landscape")
	var size := Vector2i(1280, 720) if landscape \
		else Vector2i(720, 1280)
	root.size = size
	if label.begins_with("avatar"):
		_avatar_shot(landscape)
	elif label.begins_with("structures"):
		_structures_shot(landscape)
	elif label.begins_with("farm"):
		var packed: PackedScene = load("res://homestead.tscn")
		var scene = packed.instantiate()
		root.add_child(scene)
		for i in 4:
			await process_frame
		# Wide yard framing for the building read: the
		# live camera hugs the house corner, the render
		# pulls back so house, stations, coop, locked
		# land, and you on the path all read at once.
		scene._cam_target = Vector3(0, 0, 1.5)
		scene._cam_zoom = 2.35 if landscape else 2.9
		if scene._avatar != null:
			scene._avatar.position = Vector3(0, 0, 7.5)
			scene._avatar_target = Vector3(0, 0, 7.5)
			scene._avatar.rotation.y = 2.7
	elif label.begins_with("map"):
		var packed: PackedScene = load("res://expedition.tscn")
		root.add_child(packed.instantiate())
	root.size = size
	for i in 14:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
