extends SceneTree
## Painted icon set and monster card frame: all 114 shipped
## icons exist at 256x256 with alpha, manifest tells the
## truth about every one, six bloodline emblems and both
## card frames ship, and roster wires frame, emblems, stat
## and part icons plus painted prev/next arrows. No emoji
## glyphs in roster: painted icons carry the UI.
## Icon wiring slice: IconSet maps every core id (parts,
## gambit conditions and actions, jobs, nodes, resources,
## meals) to a shipped file, junk falls back generic, and
## battle, lab, map, and farm wire the set beside words.

const IconSet = preload("res://src/icon_set.gd")
const Battle = preload("res://src/battle.gd")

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

	# Every shipped icon_*.webp on disk: 114, 256x256, alpha,
	# and a manifest entry whose bytes and sha256 are true.
	var dir := DirAccess.open("res://assets/icons")
	check("icons dir opens", dir != null)
	var icons: Array = []
	if dir != null:
		for fn in dir.get_files():
			if fn.begins_with("icon_") and fn.ends_with(".webp"):
				icons.append(fn)
	icons.sort()
	check("114 painted icons ship", icons.size() == 114)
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

	# IconSet completeness: every id the core can name
	# resolves to a shipped icon file.
	for entry in Battle.GAMBIT_CONDITIONS:
		var icon_name := IconSet.condition_icon(String(entry["id"]))
		check("condition icon %s" % entry["id"],
			FileAccess.file_exists(IconSet.path(icon_name)))
	for entry in Battle.GAMBIT_ACTIONS:
		var icon_name := IconSet.action_icon(String(entry["id"]))
		check("action icon %s" % entry["id"],
			FileAccess.file_exists(IconSet.path(icon_name)))
	for part_id in IconSet.PARTS:
		check("part icon maps %s" % part_id,
			IconSet.part_icon(part_id) == "icon_part_" + part_id)
	for table in [IconSet.JOBS, IconSet.NODES,
			IconSet.RESOURCES, IconSet.MEALS, IconSet.ACTIONS,
			IconSet.CONDITIONS, IconSet.ITEMS, IconSet.TOOLS,
			IconSet.GEAR]:
		for key in table:
			check("table icon ships %s" % table[key],
				FileAccess.file_exists(IconSet.path(table[key])))
	# Fallback generic, never a missing file. Positive
	# control: a known part does not fall back.
	check("junk part falls to slot generic",
		IconSet.part_icon("junk", "tail") == "icon_part_tail")
	check("junk slot falls to objective generic",
		IconSet.part_icon("junk", "junk") == IconSet.GENERIC)
	check("junk condition falls to gambit generic",
		IconSet.condition_icon("junk") == "icon_ui_gambit")
	check("junk job node resource meal fall generic",
		IconSet.job_icon("junk") == IconSet.GENERIC
		and IconSet.node_icon("junk") == IconSet.GENERIC
		and IconSet.resource_icon("junk") == IconSet.GENERIC
		and IconSet.meal_icon("junk") == IconSet.GENERIC)
	check("junk item tool gear fall generic",
		IconSet.item_icon("junk") == IconSet.GENERIC
		and IconSet.tool_icon("junk") == IconSet.GENERIC
		and IconSet.gear_icon("junk") == IconSet.GENERIC)
	check("known part keeps its own face",
		IconSet.part_icon("ember_lob", "head")
			== "icon_part_ember_lob")
	# Phone-size textures, cached, junk still renders.
	var tex := IconSet.texture("icon_part_ember_lob", 34)
	check("icon texture phone size", tex != null
		and tex.get_width() == 34 and tex.get_height() == 34)
	check("icon texture cached",
		IconSet.texture("icon_part_ember_lob", 34) == tex)
	check("junk icon texture falls back",
		IconSet.texture("icon_junk", 34) != null)
	# Button and chip helpers keep the words.
	var probe := Button.new()
	probe.text = "Head"
	IconSet.on_button(probe, "icon_part_ember_lob", 34)
	check("on_button sets icon keeps text",
		probe.icon != null and probe.text == "Head"
		and not probe.expand_icon)
	probe.free()
	var chip := IconSet.chip("icon_res_wood", "Wood 3", 36, 24)
	check("chip carries icon and words",
		chip.get_node("ChipIcon").texture != null
		and chip.get_node("ChipLabel").text == "Wood 3")
	chip.free()
	# Every scene wires the set beside its words.
	for scene_file in ["main.gd", "fusion_lab.gd",
			"expedition.gd", "homestead.gd"]:
		var body := FileAccess.get_file_as_string(
			"res://" + scene_file)
		check("%s wires IconSet" % scene_file,
			body.contains("IconSet.on_button"))
	var main_body := FileAccess.get_file_as_string("res://main.gd")
	for needle in ["IconSet.part_icon", "IconSet.condition_icon",
			"IconSet.action_icon"]:
		check("battle wires %s" % needle, main_body.contains(needle))
	var lab_body := FileAccess.get_file_as_string(
		"res://fusion_lab.gd")
	check("lab preview sockets wired",
		lab_body.contains("PreviewSockets")
		and lab_body.contains("_refresh_sockets"))
	var map_body := FileAccess.get_file_as_string(
		"res://expedition.gd")
	check("map node and resource icons wired",
		map_body.contains("NodeIcon_")
		and map_body.contains("Resource_")
		and map_body.contains("IconSet.resource_icon"))
	var farm_body := FileAccess.get_file_as_string(
		"res://homestead.gd")
	check("farm job icons wired",
		farm_body.contains("IconSet.job_icon")
		and farm_body.contains("IconSet.item_icon"))
	# Your weapons are yours (Micheal, 2026-12-26: Strike
	# wore the ember dragon head). Avatar verbs resolve to
	# human weapon faces, distinct from every creature
	# head, and battle buttons read the avatar table.
	check("avatar strike is ember spear",
		IconSet.avatar_icon("strike") == "icon_avatar_strike")
	check("avatar club is wooden club",
		IconSet.avatar_icon("club") == "icon_avatar_club")
	check("avatar net is coil face cloak",
		IconSet.avatar_icon("net") == "icon_gear_net_coil"
		and IconSet.avatar_icon("face") == "icon_gear_cloak"
		and IconSet.avatar_icon("junk") == "icon_gear_cloak")
	var avatar_faces := [IconSet.avatar_icon("strike"),
		IconSet.avatar_icon("club"), IconSet.avatar_icon("net"),
		IconSet.avatar_icon("face")]
	var heads_clean := true
	for head_id in ["ember_lob", "vine_lash", "ram", "rend",
			"arc_beak", "bile_spit"]:
		if IconSet.part_icon(head_id, "head") in avatar_faces:
			heads_clean = false
	check("avatar faces borrow no creature head", heads_clean)
	check("avatar unit face is cloak not parts",
		IconSet.unit_icon({"player_avatar": true,
			"parts": {"head": "ember_lob"}})
			== IconSet.avatar_icon("face"))
	check("battle buttons wear avatar weapons",
		main_body.contains('IconSet.avatar_icon("strike")')
		and main_body.contains('IconSet.avatar_icon("club")')
		and not main_body.contains(
			'part_icon("ember_lob", "head")'))

	print("RESULT %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
