extends SceneTree
## Eyes-on animation slice 6 renders: signature beats in the
## real battle scene. Six beats across families, apex and
## forbidden included, frame strips portrait and landscape.
## Usage under xvfb:
## godot --path . --resolution 1280x720 -s tools/anim6_render.gd

const Body = preload("res://src/creature_body.gd")
const Creatures = preload("res://src/creatures.gd")
const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/anim6_renders/"

# Beat, dominant, second. Apex kiln, apex briar, forbidden
# tar, forbidden furnace, apex thunderhead, meteor rider.
const BEATS := [
	["Everburn", "kiln", "kiln"],
	["World-Root", "briar", "briar"],
	["Tar Pit", "shell", "mire"],
	["Blood Furnace", "kiln", "fang"],
	["Thunderhead", "gale", "gale"],
	["Meteor", "shell", "gale"],
]


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x", img.get_height())


func _wait(seconds: float) -> void:
	var start := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - start) / 1000.0 < seconds:
		await process_frame


func _init() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var only := OS.get_cmdline_user_args()
	var entries := [["portrait", Vector2i(720, 1280)],
		["landscape", Vector2i(1280, 720)]]
	if only.size() > 0:
		entries = entries.filter(
			func(e): return String(e[0]) == only[0])
	for entry in entries:
		var orientation := String(entry[0])
		var size: Vector2i = entry[1]
		root.size = size
		var scene: Node = load("res://main.tscn").instantiate()
		root.add_child(scene)
		root.size = size
		for i in range(20):
			await process_frame
		scene.set("paused", true)
		var bodies: Dictionary = scene.get("_bodies")
		for id in bodies:
			(bodies[id] as Node3D).visible = false
		(scene.get("_body_moves") as Dictionary).clear()
		for ring_name in ["_actor_ring", "_target_ring"]:
			var scene_ring: Node3D = scene.get(ring_name)
			if scene_ring:
				scene_ring.visible = false
		scene.set("_cam_target", Vector3(-0.75, 0.3, 0.1))
		scene.set("_cam_zoom", 0.55)
		scene.call("_apply_camera")
		var world: Node3D = scene.get("_world")
		for b in range(BEATS.size()):
			var beat: Array = BEATS[b]
			var creature := Creatures.starter(
				String(beat[1]), Vector2i.ZERO)
			creature["second"] = String(beat[2])
			creature["id"] = "sig%d" % b
			var body := Body.build(creature)
			world.add_child(body)
			body.position = Vector3(-0.75, 0.35, 0.1)
			body.rotation.y = deg_to_rad(-30.0)
			bodies["sig%d" % b] = body
			await _wait(0.25)
			scene.call("_signature_tell", "sig%d" % b,
				String(beat[0]))
			await _wait(0.45)
			await _shot(OUT_DIR + "sig_%s_f%d.png" % [
				orientation, b])
			await _wait(1.60)
			body.visible = false
			bodies.erase("sig%d" % b)
		root.remove_child(scene)
		scene.queue_free()
		await process_frame
		await process_frame
	print("ANIM6_RENDER_DONE")
	quit(0)
