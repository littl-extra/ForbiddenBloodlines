extends SceneTree
## Eyes-on animation slice 5 renders: poise net window tell,
## net throw arc spin drape cinch struggle, reveal burst and
## card stamp, failed net bounce. Real battle scene, frame
## strips portrait and landscape. Usage under xvfb:
## godot --path . --resolution 1280x720 -s tools/anim5_render.gd

const Body = preload("res://src/creature_body.gd")
const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/anim5_renders/"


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
		var ids := bodies.keys()
		var thrower: Node3D = bodies[ids[0]]
		var prey: Node3D = bodies[ids[ids.size() - 1]]
		for id in ids:
			var b: Node3D = bodies[id]
			b.visible = b == thrower or b == prey
		(scene.get("_body_moves") as Dictionary).clear()
		scene.set("_cam_target", Vector3(-0.75, 0.3, 0.1))
		scene.set("_cam_zoom", 0.80)
		scene.call("_apply_camera")
		thrower.position = Vector3(-2.6, 0.35, 0.6)
		prey.position = Vector3(0.4, 0.35, -0.4)
		thrower.rotation.y = deg_to_rad(-35.0)
		prey.rotation.y = deg_to_rad(25.0)
		# Net window open: stunned, Keep, poise full, urgency 1.
		prey.call("set_state", "stun")
		Body.apply_status_tells(prey, {}, true)
		Body.apply_keep_tell(prey, true)
		Body.apply_poise_tell(prey, 20.0, 20.0, true)
		Body.apply_net_window(prey, true, 1)
		await _wait(0.35)
		await _shot(OUT_DIR + "window_" + orientation + "_f0.png")
		await _wait(0.30)
		await _shot(OUT_DIR + "window_" + orientation + "_f1.png")
		# Throw: arc spin, drape, struggle cinch, reveal.
		Body.apply_net_window(prey, false, 0)
		scene.call("_throw_net_visual",
			thrower.position + Vector3(0, 1.0, 0),
			prey.position + Vector3(0, 0.8, 0), true)
		prey.call("play_capture_struggle")
		await _wait(0.32)
		await _shot(OUT_DIR + "net_" + orientation + "_f0.png")
		await _wait(0.42)
		await _shot(OUT_DIR + "net_" + orientation + "_f1.png")
		await _wait(0.48)
		await _shot(OUT_DIR + "net_" + orientation + "_f2.png")
		await _wait(0.45)
		prey.call("play_reveal_ceremony")
		var unit := {"name": "Ember Pup", "dominant": "kiln",
			"tier": 2}
		scene.call("_capture_reveal", unit, prey.position)
		await _wait(0.22)
		await _shot(OUT_DIR + "net_" + orientation + "_f3.png")
		await _wait(0.55)
		await _shot(OUT_DIR + "net_" + orientation + "_f4.png")
		# Failed net bounces off slack.
		await _wait(1.2)
		scene.call("_throw_net_visual",
			thrower.position + Vector3(0, 1.0, 0),
			prey.position + Vector3(0, 0.8, 0), false)
		await _wait(0.72)
		await _shot(OUT_DIR + "failed_" + orientation + "_f0.png")
		root.remove_child(scene)
		scene.queue_free()
		await process_frame
		await process_frame
	print("ANIM5_RENDER_DONE")
	quit(0)
