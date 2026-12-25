extends SceneTree
## Button bounds and overlap at the three canvas shapes
## a player can hold: tall portrait, landscape, and the
## squarer wide frame between (a 960x720 window reads as
## a 1280x960 canvas under expand stretch). Every visible
## button must sit inside the canvas and clear neighbours.

const Screen = preload("res://src/screen_scale.gd")

const SCENES := ["title", "expedition", "main",
	"homestead", "fusion_lab", "roster"]
const SIZES := [Vector2(720, 1600), Vector2(1600, 720),
	Vector2(1280, 960)]

var passes := 0
var fails := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
		print("PASS ", label)
	else:
		fails += 1
		print("FAIL ", label)


func _init() -> void:
	_run()


func _run() -> void:
	# Safe-area clamp math, pure.
	check("clamp shifts right-edge rect left",
		Screen.clamp_into(Rect2(1500, 100, 190, 84),
			Rect2(60, 0, 1480, 720)) == Vector2(-150, 0))
	check("clamp leaves inside rect alone",
		Screen.clamp_into(Rect2(100, 100, 190, 84),
			Rect2(60, 0, 1480, 720)) == Vector2.ZERO)
	check("clamp shifts notch-side rect right",
		Screen.clamp_into(Rect2(10, 100, 190, 84),
			Rect2(60, 0, 1480, 720)) == Vector2(50, 0))

	for scene_name in SCENES:
		var packed: PackedScene = load(
			"res://%s.tscn" % scene_name)
		var scene = packed.instantiate()
		root.add_child(scene)
		await process_frame
		await process_frame
		for size in SIZES:
			root.size = Vector2i(size)
			root.content_scale_size = Vector2i(size)
			await process_frame
			Screen.layout(scene, size)
			var buttons: Array = []
			for node in scene.find_children(
					"*", "Button", true, false):
				var b := node as Button
				if b.is_visible_in_tree() and b.size.x > 0.0:
					buttons.append(b)
			var inside := true
			var clear := true
			var worst := ""
			for b in buttons:
				var r: Rect2 = b.get_global_rect()
				if r.position.x < -2.0 or r.position.y < -2.0 \
						or r.end.x > size.x + 2.0 \
						or r.end.y > size.y + 2.0:
					inside = false
					worst = "%s %s" % [b.text, r]
			for i in buttons.size():
				for j in range(i + 1, buttons.size()):
					var overlap: Rect2 = buttons[i] \
						.get_global_rect().intersection(
							buttons[j].get_global_rect())
					if overlap.size.x > 2.0 \
							and overlap.size.y > 2.0:
						clear = false
						worst = "%s x %s" % [
							buttons[i].text, buttons[j].text]
			check("%s buttons inside %dx%d (%d)%s" % [
				scene_name, size.x, size.y, buttons.size(),
				"" if inside else " worst " + worst], inside)
			check("%s buttons clear %dx%d%s" % [
				scene_name, size.x, size.y,
				"" if clear else " worst " + worst], clear)
		root.remove_child(scene)
		scene.queue_free()
		await process_frame

	print("RESULT %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
