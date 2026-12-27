extends SceneTree
## Button bounds and overlap at the three canvas shapes
## a player can hold: tall portrait, landscape, and the
## squarer wide frame between (a 960x720 window reads as
## a 1280x960 canvas under expand stretch). Every visible
## button must sit inside the canvas and clear neighbours.

const Screen = preload("res://src/screen_scale.gd")
const RosterScene = preload("res://roster.gd")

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

	# Roster landscape page centered like portrait:
	# card dead center, arrows mirrored flanking it,
	# Map and Squad matched opposite corners, counter
	# centered above the card, at both wide canvases.
	for size in [Vector2(1280, 720), Vector2(1600, 720),
			Vector2(1280, 960)]:
		var card := RosterScene.wide_rect("card", size)
		var prev := RosterScene.wide_rect("prev", size)
		var next := RosterScene.wide_rect("next", size)
		var map_b := RosterScene.wide_rect("map", size)
		var squad := RosterScene.wide_rect("squad", size)
		var counter := RosterScene.wide_rect("counter", size)
		var settings_b := RosterScene.wide_rect("settings", size)
		var tag := "%dx%d" % [size.x, size.y]
		check("roster card centered " + tag,
			absf(card.get_center().x - size.x * 0.5) < 0.01
			and absf(card.get_center().y - size.y * 0.5) < 0.01)
		check("roster arrows flank mirrored " + tag,
			prev.end.x < card.position.x
			and next.position.x > card.end.x
			and absf(prev.get_center().y
				- card.get_center().y) < 0.01
			and absf((size.x - prev.get_center().x)
				- next.get_center().x) < 0.01
			and prev.size == next.size)
		check("roster map squad opposite matched " + tag,
			map_b.size == squad.size
			and absf(map_b.position.x
				- (size.x - squad.end.x)) < 0.01
			and map_b.position.y == squad.position.y)
		check("roster settings clear of page " + tag,
			settings_b.position.x >= 0.0
			and settings_b.end.y <= size.y
			and not settings_b.intersects(card)
			and not settings_b.intersects(prev)
			and not settings_b.intersects(next)
			and not settings_b.intersects(map_b)
			and not settings_b.intersects(squad)
			and not settings_b.intersects(counter))
		check("roster counter centered above card " + tag,
			absf(counter.get_center().x - size.x * 0.5) < 0.01
			and counter.end.y <= card.position.y)
	check("roster wide junk rect empty",
		RosterScene.wide_rect("junk", Vector2(1280, 720))
			== Rect2())
	check("roster no title button",
		not FileAccess.get_file_as_string("res://roster.gd")
			.contains("\"Title\""))

	# New Game intro tells the locked start truth (TODO 2):
	# you plus one creature, four plots. The confirm panel
	# it replaced must not peek out behind it.
	var title_scene = load("res://title.tscn").instantiate()
	root.add_child(title_scene)
	await process_frame
	await process_frame
	title_scene._show_panel(title_scene.get("_confirm_panel"))
	title_scene._show_intro()
	await process_frame
	var intro_text := ""
	var intro_wrap := 0.0
	var to_farm := false
	for node in title_scene.find_children("*", "Label", true, false):
		if (node as Label).text.contains("empire starts"):
			intro_text = (node as Label).text
			intro_wrap = (node as Label).custom_minimum_size.x
	for node in title_scene.find_children("*", "Button", true, false):
		if (node as Button).text == "To the Farm" \
				and (node as Button).is_visible_in_tree():
			to_farm = true
	check("intro says you and one creature",
		intro_text.contains("You and one creature")
		and not intro_text.contains("Three creatures"))
	check("intro hides the confirm behind it",
		not (title_scene.get("_confirm_panel") as Control).visible
		and to_farm)
	root.size = Vector2i(720, 1280)
	root.content_scale_size = Vector2i(720, 1280)
	await process_frame
	Screen.layout(title_scene, Vector2(720, 1280))
	await process_frame
	var farm_rect := Rect2()
	for node in title_scene.find_children("*", "Button", true, false):
		if (node as Button).text == "To the Farm":
			farm_rect = (node as Button).get_global_rect()
	# No wrap width, the label's unwrapped line blows the
	# panel up and the fit sweep shrinks it off screen:
	# the intro dimmed the title and showed nothing.
	check("intro words wrap inside the panel",
		intro_wrap >= 400.0 and intro_wrap <= 560.0)
	check("intro panel on screen portrait",
		farm_rect.size.x > 200.0
		and farm_rect.position.x >= 0.0
		and farm_rect.position.y >= 0.0
		and farm_rect.end.x <= 720.0
		and farm_rect.end.y <= 1280.0)
	root.remove_child(title_scene)
	title_scene.queue_free()
	await process_frame

	print("RESULT %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
