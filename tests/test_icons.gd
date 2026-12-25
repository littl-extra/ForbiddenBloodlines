extends SceneTree
## Painted icon set and monster card frame: all 88 shipped
## icons exist at 256x256 with alpha, manifest tells the
## truth about every one, six bloodline emblems and both
## card frames ship, and roster wires frame, emblems, stat
## and part icons plus painted prev/next arrows. No emoji
## glyphs in roster: painted icons carry the UI.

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
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(
		"res://assets/manifest.json"))
	check("manifest parses", manifest is Dictionary)
	var entries: Array = []
	if manifest is Dictionary:
		entries = manifest.get("assets", [])
	var by_path := {}
	for entry in entries:
		by_path[String(entry.get("path", ""))] = entry

	# Every shipped icon_*.webp on disk: 88, 256x256, alpha,
	# and a manifest entry whose bytes and sha256 are true.
	var dir := DirAccess.open("res://assets/icons")
	check("icons dir opens", dir != null)
	var icons: Array = []
	if dir != null:
		for fn in dir.get_files():
			if fn.begins_with("icon_") and fn.ends_with(".webp"):
				icons.append(fn)
	icons.sort()
	check("88 painted icons ship", icons.size() == 88)
	for fn in icons:
		var path: String = "res://assets/icons/" + fn
		var img := Image.load_from_file(path)
		var ok := img != null and img.get_width() == 256 \
			and img.get_height() == 256
		if ok:
			ok = img.detect_alpha() != Image.ALPHA_NONE
		var entry: Dictionary = by_path.get("assets/icons/" + fn, {})
		if ok:
			ok = not entry.is_empty() \
				and int(entry.get("width", 0)) == 256 \
				and int(entry.get("height", 0)) == 256 \
				and int(entry.get("bytes", -1)) == \
					FileAccess.open(path, FileAccess.READ).get_length() \
				and String(entry.get("sha256", "")) == \
					FileAccess.get_sha256(path) \
				and String(entry.get("source_master", "")) \
					.begins_with("icon_sheet_")
		check("icon true %s" % fn, ok)

	# Six bloodline emblems at their roster paths.
	for bloodline in ["kiln", "briar", "shell", "fang", "gale", "mire"]:
		var path: String = "res://assets/icons/emblem_%s.webp" % bloodline
		check("emblem ships %s" % bloodline,
			FileAccess.file_exists(path)
			and by_path.has("assets/icons/emblem_%s.webp" % bloodline))

	# All 24 part-specific icons ship by part id, one per
	# part in the bloodline tables, manifest-true above.
	for part_id in ["ember_lob", "vine_lash", "ram", "rend",
			"arc_beak", "bile_spit", "blast_hop", "rootstride",
			"burrow", "pounce", "wings", "slither", "char_skin",
			"sap_skin", "plating", "blood_scent", "slipstream",
			"ooze", "smoke_veil", "pollen_puff", "upheave",
			"mark", "tailwind", "siphon"]:
		check("part icon ships %s" % part_id,
			FileAccess.file_exists(
				"res://assets/icons/icon_part_%s.webp" % part_id)
			and by_path.has(
				"assets/icons/icon_part_%s.webp" % part_id))

	# Card frame and its alpha-window variant; the window
	# really is cut, so the live 3D portrait shows through.
	for path in ["res://assets/cards/card_frame.webp",
			"res://assets/cards/card_frame_window.webp"]:
		check("card frame ships %s" % path.get_file(),
			FileAccess.file_exists(path)
			and by_path.has(path.trim_prefix("res://")))
	var frame_img := Image.load_from_file(
		"res://assets/cards/card_frame_window.webp")
	check("window frame loads 1080 wide", frame_img != null
		and frame_img.get_width() == 1080
		and frame_img.get_height() == 1536)
	if frame_img != null:
		var center := frame_img.get_pixel(540, 600)
		var banner := frame_img.get_pixel(540, 160)
		check("portrait window is alpha cut", center.a < 0.05)
		check("banner stays painted", banner.a > 0.95)

	# Roster wires the painted set, and carries no emoji or
	# glyph arrows: prev/next are painted icon buttons.
	var roster := FileAccess.get_file_as_string("res://roster.gd")
	for needle in ["card_frame_window.webp", "emblem_%s.webp",
			"icon_stat_%s.webp", "icon_part_%s.webp",
			"icon_action_retreat.webp", "icon_action_advance.webp",
			"expand_icon", "tooltip_text"]:
		check("roster wires %s" % needle, roster.contains(needle))
	var emoji := false
	for i in roster.length():
		if roster.unicode_at(i) > 0x2500:
			emoji = true
	check("no emoji glyphs in roster", not emoji)
	check("no glyph arrows in roster",
		not roster.contains('button("<"')
		and not roster.contains('button(">"'))

	print("RESULT %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
