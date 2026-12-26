extends SceneTree
## Painted backdrop plates: aspect pick, shipped files,
## manifest truth, fallback, and live orientation swap.
## Map and roster carry no plate by law, pinned here so
## nobody wires one in by accident.

const Backdrop = preload("res://src/backdrop.gd")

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
	# Aspect pick, pure.
	check("portrait size picks portrait",
		Backdrop.orientation_for(Vector2(720, 1280)) == "portrait")
	check("landscape size picks wide",
		Backdrop.orientation_for(Vector2(1280, 720)) == "wide")
	check("square size picks portrait",
		Backdrop.orientation_for(Vector2(960, 960)) == "portrait")
	check("tall phone picks portrait",
		Backdrop.orientation_for(Vector2(720, 1600)) == "portrait")
	check("wide tablet picks wide",
		Backdrop.orientation_for(Vector2(1600, 1000)) == "wide")

	# Scene law: five plates, roster none. Map plate
	# landed on Micheal's word 2026-12-25.
	for scene_name in ["title", "battle", "lab", "farm", "map"]:
		check("%s is a backdrop scene" % scene_name,
			Backdrop.is_known(scene_name))
	check("map plate is known by its scene name",
		Backdrop.is_known("map"))
	check("roster has no plate", not Backdrop.is_known("roster"))
	check("bogus scene path is empty fallback",
		Backdrop.path_for("bogus", Vector2(720, 1280)) == "")

	# All eight shipped plates exist at the picked paths.
	for scene_name in Backdrop.SCENES:
		for size in [Vector2(720, 1280), Vector2(1280, 720)]:
			var path := Backdrop.path_for(scene_name, size)
			check("%s plate exists %s" % [scene_name, path],
				FileAccess.file_exists(path))

	# Manifest tells the truth about every shipped asset.
	var manifest_text := FileAccess.get_file_as_string(
		"res://assets/manifest.json")
	var manifest = JSON.parse_string(manifest_text)
	check("manifest parses", manifest is Dictionary)
	var entries: Array = []
	if manifest is Dictionary:
		entries = manifest.get("assets", [])
	check("manifest lists one hundred thirty-four assets", entries.size() == 134)
	for entry in entries:
		var path := "res://" + String(entry.get("path", ""))
		var ok := FileAccess.file_exists(path)
		if ok:
			var f := FileAccess.open(path, FileAccess.READ)
			ok = f != null and f.get_length() == int(entry.get("bytes", -1))
		if ok:
			ok = FileAccess.get_sha256(path) == String(
				entry.get("sha256", ""))
		check("manifest true %s" % path, ok)

	# Fallback: bogus install leaves the scene untouched.
	var host := Node3D.new()
	root.add_child(host)
	await process_frame
	var before := host.get_child_count()
	check("bogus install returns null",
		Backdrop.install(host, "bogus") == null)
	check("bogus install adds nothing",
		host.get_child_count() == before)

	# Live install: behind the 3D, never eats input, and
	# flipping orientation swaps the plate.
	root.size = Vector2i(720, 1280)
	var layer = Backdrop.install(host, "title")
	await process_frame
	await process_frame
	check("install returns a layer", layer != null)
	if layer != null:
		check("backdrop sits behind the 3D", layer.layer == -10)
		var rect: TextureRect = layer.get_node_or_null("BackdropPlate")
		check("plate rect exists", rect != null)
		if rect != null:
			check("plate never eats input",
				rect.mouse_filter == Control.MOUSE_FILTER_IGNORE)
			check("portrait plate loaded",
				rect.texture != null and rect.texture.resource_path
					== "res://assets/backgrounds/bg_title_portrait.webp")
			root.size = Vector2i(1280, 720)
			await process_frame
			await process_frame
			await process_frame
			check("flip to landscape swaps to wide plate",
				rect.texture != null and rect.texture.resource_path
					== "res://assets/backgrounds/bg_title_wide.webp")
			root.size = Vector2i(720, 1280)
			await process_frame
			await process_frame
			await process_frame
			check("flip back swaps to portrait plate",
				rect.texture != null and rect.texture.resource_path
					== "res://assets/backgrounds/bg_title_portrait.webp")

	print("RESULT %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
