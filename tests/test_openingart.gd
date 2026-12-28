extends SceneTree
## Opening and takeover presentation law (Micheal,
## 2026-12-26). Pins: day-one Thorn Den name and
## distance only, no dictated instruction strings,
## guide through fog with structure hidden,
## no cache in the explored opening by core truth,
## farmstead ownership dressing per state, takeover
## seal spec reading yield and rewards exactly as
## core paid them, manual and gear faces prep only,
## reduce-motion rest, and scene wiring for card,
## guide, panel, and dismiss.

const OpeningArt = preload("res://src/opening_art.gd")
const Expedition = preload("res://src/expedition.gd")
const Structures = preload("res://src/map_structures.gd")
const IconSet = preload("res://src/icon_set.gd")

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


func _names(pieces: Array) -> Dictionary:
	var out := {}
	for piece in pieces:
		out[String(piece["name"])] = piece
	return out


func _run() -> void:
	# Core opening truth, read firsthand: home and
	# Thorn Den positions, distance, fog, and caches.
	var world = Expedition.new()
	var home: Dictionary = world.node_by_id("homestead")
	var den: Dictionary = world.node_by_id("den_briar")
	var farm: Dictionary = world.node_by_id("farmstead")
	check("opening places exist in core",
		not home.is_empty() and not den.is_empty()
		and not farm.is_empty())
	var distance := Expedition._hex_distance(
		world.warband_pos, den["pos"])
	check("thorn den distance is core truth",
		distance == 5 and world.warband_pos == home["pos"])
	check("thorn den starts in fog",
		not world.is_explored(den["pos"]))
	var opening_caches := 0
	for key in world.explored:
		var parts := String(key).split(",")
		var cell := Vector2i(int(parts[0]), int(parts[1]))
		if Expedition.cache_at(cell) != "":
			opening_caches += 1
	check("no cache competes in explored opening",
		opening_caches == 0)
	# Positive control: caches exist farther out, so
	# the zero above is core placement, not blindness.
	var far_caches := 0
	for y in range(Expedition.MAP_H):
		for x in range(Expedition.MAP_W):
			if Expedition.cache_at(Vector2i(x, y)) != "":
				far_caches += 1
	check("caches exist beyond the opening",
		far_caches > 100)

	# Objective spec: opening read plain, guide shown,
	# structure hidden, camera framing presentation.
	var spec := OpeningArt.objective_spec({
		"day": 1, "objective_id": "den_briar",
		"objective_text": "Objective: march to the Thorn Den and Fight.",
		"target_name": "Thorn Den",
		"delta": Vector2i(den["pos"]) - world.warband_pos,
		"distance": distance, "explored_target": false,
		"roster_size": 1})
	check("opening headline is place name only",
		bool(spec["is_opening"])
		and String(spec["headline"]) == "Thorn Den")
	check("opening card carries no instruction lines",
		String(spec["action"]) == ""
		and String(spec["detail"]) == "")
	check("opening distance is number only",
		String(spec["distance_text"]) == "5 hex")
	check("guide shows through fog structure does not",
		bool(spec["guide_shown"])
		and not bool(spec["structure_shown"]))
	check("opening camera blends toward den",
		float(spec["camera_blend"]) > 0.3
		and float(spec["camera_blend"]) < 0.75
		and float(spec["zoom_portrait"]) > 1.15
		and float(spec["zoom_portrait"]) < 1.4
		and float(spec["zoom_landscape"]) < 1.4)
	var later := OpeningArt.objective_spec({
		"day": 3, "objective_id": "farmstead",
		"objective_text": "Objective: claim the Old Farmstead.",
		"target_name": "Old Farmstead",
		"delta": Vector2i(4, 0), "distance": 4,
		"explored_target": true, "roster_size": 2})
	check("later objective is place and distance only",
		not bool(later["is_opening"])
		and String(later["headline"]) == "Old Farmstead"
		and String(later["distance_text"]) == "4 hex"
		and String(later["action"]) == ""
		and String(later["detail"]) == ""
		and bool(later["structure_shown"])
		and float(later["camera_blend"]) == 0.0)
	var no_target := OpeningArt.objective_spec({
		"day": 2, "objective_id": "", "objective_text": "",
		"target_name": "", "delta": Vector2i.ZERO,
		"distance": 0, "explored_target": false,
		"roster_size": 2})
	check("no target invents no guide or words",
		not bool(no_target["guide_shown"])
		and String(no_target["headline"]) == ""
		and String(no_target["action"]) == ""
		and String(no_target["detail"]) == ""
		and String(no_target["distance_text"]) == "")

	# Farmstead ownership dressing per state.
	var claimed := _names(Structures.pieces_for(
		"farmstead", true, false))
	var wild := _names(Structures.pieces_for(
		"farmstead", false, false))
	var raided := _names(Structures.pieces_for(
		"farmstead", true, true))
	check("claimed farmstead wears banner and lanterns",
		claimed.has("claim_banner")
		and claimed.has("claim_banner_diamond")
		and claimed.has("claim_lantern")
		and claimed.has("claim_flower_box")
		and claimed.has("claim_path_stone"))
	check("wild farmstead wears bramble and dark lantern",
		wild.has("wild_bramble")
		and wild.has("wild_lantern_dark")
		and wild.has("wild_broken_rail")
		and not wild.has("claim_banner"))
	check("raided farmstead loses claimed dressing",
		raided.has("wild_banner")
		and not raided.has("claim_banner")
		and not raided.has("claim_lantern"))
	check("claimed banner role is indigo gold trim",
		String(claimed["claim_banner"]["role"]) == "banner"
		and Structures.role_color("banner", true, false,
			false) != Structures.role_color("banner",
			false, false, false)
		and Structures.role_color("trim", true, false,
			false) != Structures.role_color("trim",
			true, true, false))
	check("claimed label clears banner pole",
		Structures.label_height("farmstead", true, false)
			> Structures.height_of("farmstead", true, false)
		and Structures.height_of("farmstead", true, false)
			< Structures.height_of("stronghold"))
	check("base farmstead silhouette unchanged",
		Structures.pieces("farmstead").size()
			< Structures.pieces_for("farmstead", true,
				false).size()
		and _names(Structures.pieces("farmstead")).has(
			"barn_body"))

	# Takeover spec from real core claim: win the
	# farmstead in core, read rows off the result.
	var claim_world = Expedition.new()
	var claim_farm: Dictionary = claim_world.node_by_id(
		"farmstead")
	claim_world.warband_pos = claim_farm["pos"]
	var result: Dictionary = claim_world.resolve_battle(
		claim_farm, true, [], 1)
	check("core claim pays meat not yield instantly",
		bool(result["claimed"])
		and int(result["rewards"].get("raw_meat", 0)) == 1
		and not result["rewards"].has("fiber"))
	var takeover := OpeningArt.takeover_spec(claim_farm,
		result["rewards"], ["Thorn Hare"], "Sawmill")
	check("takeover title and stamp claimed",
		String(takeover["state"]) == "claimed"
		and String(takeover["stamp"]) == "CLAIMED"
		and String(takeover["title"])
			== "Old Farmstead is yours")
	var yield_rows: Array = takeover["yield_rows"]
	check("yield rows match core farmstead yield",
		yield_rows.size() == 2
		and String(yield_rows[0]["item"]) == "fiber"
		and int(yield_rows[0]["amount"]) == 2
		and String(yield_rows[0]["amount_text"]) == "2"
		and String(yield_rows[1]["item"]) == "wheat_seed"
		and String(yield_rows[1]["label"]) == "Wheat Seed"
		and String(yield_rows[1]["cadence"]) == "every day")
	var reward_rows: Array = takeover["reward_rows"]
	check("won rows match core rewards with plus",
		reward_rows.size() == 1
		and String(reward_rows[0]["item"]) == "raw_meat"
		and String(reward_rows[0]["amount_text"]) == "+1"
		and String(reward_rows[0]["cadence"]) == "won now"
		and String(reward_rows[0]["icon"])
			== IconSet.item_icon("raw_meat"))
	check("takeover next is place name only",
		String(takeover["next_text"]) == "Sawmill"
		and String(takeover["state_line"]) == ""
		and String(takeover["pantry_note"]) == ""
		and String(takeover["button_text"]) == "March on")
	var sentence_next := OpeningArt.takeover_spec(
		claim_farm, {}, [],
		"Objective: claim the Sawmill. Production feeds fusion.")
	check("takeover refuses dictated next sentence",
		String(sentence_next["next_text"]) == "")
	var wild_spec := OpeningArt.takeover_spec(farm, {}, [],
		"")
	check("unclaimed takeover claims nothing",
		String(wild_spec["state"]) == "wild"
		and String(wild_spec["stamp"]) == "WILD HELD"
		and String(wild_spec["state_line"]) == ""
		and (wild_spec["reward_rows"] as Array).is_empty())
	var raided_node := claim_farm.duplicate(true)
	raided_node["raided"] = true
	var raided_spec := OpeningArt.takeover_spec(
		raided_node, {}, [], "")
	check("raided takeover reads taken back",
		String(raided_spec["state"]) == "raided"
		and String(raided_spec["stamp"]) == "RAIDED"
		and String(raided_spec["state_line"])
			== "Pays nothing")
	var junk := OpeningArt.takeover_spec({}, {"junk": 0},
		["", " "], "")
	check("junk takeover invents no rows",
		(junk["yield_rows"] as Array).is_empty()
		and (junk["reward_rows"] as Array).is_empty()
		and (junk["captured"] as Array).is_empty())

	var strong_spec := OpeningArt.takeover_spec(
		{"name": "Swarm Stronghold", "kind": "stronghold",
			"claimed": true, "yield": {}},
		{"heirloom_core": 1, "squad_cap": 5}, [], "")
	check("stronghold takeover names squad growth",
		String(strong_spec["state_line"]).contains("5 march")
		and (strong_spec["reward_rows"] as Array).size() == 1
		and String(strong_spec["reward_rows"][0]["item"])
			== "heirloom_core")

	# Manual and gear faces: prep only, never claimed,
	# never inside takeover rows.
	var prep := OpeningArt.prep_faces()
	var prep_ok := prep.size() >= 6
	for face in prep:
		prep_ok = prep_ok and not bool(face["claim"]) \
			and String(face["icon"]) != ""
	check("prep faces claim nothing", prep_ok)
	var row_items := {}
	for row in yield_rows + reward_rows:
		row_items[String(row["item"])] = true
	check("prep faces stay out of reward rows",
		not row_items.has("gambit_manual")
		and not row_items.has("cloak")
		and not row_items.has("satchel"))

	# Pose: stamp settles exact, reduce rests exact,
	# junk time rests instead of NaN.
	var mid := OpeningArt.pose(0.12, false)
	check("stamp pose moves mid arrival",
		float(mid["scale"]) > 1.0
		and float(mid["alpha"]) > 0.0
		and float(mid["sparkle"]) > 0.0)
	var rest := OpeningArt.pose(0.12, true)
	check("reduce motion rests exact",
		float(rest["scale"]) == 1.0
		and float(rest["alpha"]) == 1.0
		and float(rest["tilt"]) == 0.0
		and float(rest["sparkle"]) == 0.0)
	check("junk and late pose rest exact",
		float(OpeningArt.pose(NAN, false)["scale"]) == 1.0
		and float(OpeningArt.pose(9.0, false)["alpha"])
			== 1.0)

	# Scene wiring: card words, guide in fog with no
	# den structure, takeover panel rows and dismiss.
	var scene = load("res://expedition.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	check("objective card built with headline",
		scene._objective_card != null
		and scene._objective_card.get_node_or_null(
			"ObjectiveHeadline") != null)
	var headline: Label = scene._objective_card \
		.get_node_or_null("ObjectiveHeadline")
	var distance_label: Label = scene._objective_card \
		.get_node_or_null("ObjectiveDistance")
	check("scene card reads name and distance only",
		headline != null and headline.text == "Thorn Den"
		and distance_label != null
		and distance_label.text == "5 hex"
		and scene._objective_card.get_node_or_null(
			"ObjectiveAction") == null
		and scene._objective_card.get_node_or_null(
			"ObjectiveDetail") == null)
	check("scene opening status starts silent",
		scene._status.text == "")
	check("objective card stays small",
		scene._objective_card.size.x <= 340.0
		and scene._objective_card.size.y <= 88.0)
	check("guide beacon stands in fog",
		scene._objective_beacon != null
		and scene._objective_ring != null
		and scene._dynamic.get_node_or_null(
			"ObjectiveGuideLabel") != null)
	var guide: Label3D = scene._dynamic.get_node_or_null(
		"ObjectiveGuideLabel")
	check("guide label is name and distance only",
		guide != null and guide.text == "Thorn Den\n5 hex"
		and guide.no_depth_test)
	var den_structure := false
	for child in scene._dynamic.get_children():
		if String(child.name) == "Structure_den":
			den_structure = true
	check("den structure stays hidden in fog",
		not den_structure)
	var gs = root.get_node_or_null("GameState")
	if gs != null:
		gs.expedition = scene.world
		gs.inventory = scene.world.inventory
	for i in range(10):
		scene._process(0.2)
	var cam_right: Vector3 = scene._camera \
		.global_transform.basis.x
	cam_right.y = 0
	var cam_forward: Vector3 = -scene._camera \
		.global_transform.basis.z
	cam_forward.y = 0
	var expected_arrow: float = scene.arrow_angle(
		cam_right.normalized(), cam_forward.normalized(),
		scene.hex_to_world(Vector2i(13, 100))
			- scene.hex_to_world(scene.world.warband_pos)) \
		+ PI / 2.0
	check("compass rests while beacon is in frame",
		not scene._objective_arrow.visible
		and not scene._objective_dist.visible)
	check("opening camera framed toward den",
		scene._cam_target.x
			> scene.hex_to_world(world.warband_pos).x + 1.0)
	var framed_target: Vector3 = scene._cam_target
	scene._cam_target = framed_target - Vector3(35, 0, 0)
	scene._apply_camera()
	for i in range(10):
		scene._process(0.2)
	check("compass arrow pays glyph quarter turn offscreen",
		scene._objective_arrow.visible
		and absf(scene._objective_arrow.rotation
			- expected_arrow) < 0.01
		and scene._objective_dist.text == "5 hex")
	scene._cam_target = framed_target
	scene._apply_camera()
	# Takeover panel in scene from core-claimed state.
	scene.world.node_by_id("farmstead")["claimed"] = true
	scene.show_takeover("farmstead", {"raw_meat": 1},
		["Thorn Hare"])
	await process_frame
	check("takeover panel shows in scene",
		scene._takeover_root != null
		and scene._takeover_root.visible
		and scene._takeover_root.get_node_or_null(
			"TakeoverPanel/TakeoverSeal/TakeoverStamp")
			!= null)
	var stamp: Label = scene._takeover_root.get_node_or_null(
		"TakeoverPanel/TakeoverSeal/TakeoverStamp")
	check("scene stamp reads claimed",
		stamp != null and stamp.text == "CLAIMED")
	var next_label: Label = scene._takeover_root \
		.get_node_or_null("TakeoverPanel/TakeoverNext")
	check("scene reward next is name only",
		next_label != null
		and next_label.text == "Next: Thorn Den"
		and scene._takeover_root.get_node_or_null(
			"TakeoverPanel/TakeoverPantryNote") == null)
	check("scene reward and yield rows built",
		scene._takeover_root.get_node_or_null(
			"TakeoverPanel/TakeoverRows/RewardRowGroup")
			!= null
		and scene._takeover_root.get_node_or_null(
			"TakeoverPanel/TakeoverRows/YieldRowGroup")
			!= null)
	var continue_button: Button = scene._takeover_root \
		.get_node_or_null("TakeoverPanel/TakeoverContinue")
	check("continue button standard and named",
		continue_button != null
		and continue_button.text == "March on"
		and continue_button.offset_right
			- continue_button.offset_left == 280.0
		and continue_button.offset_bottom
			- continue_button.offset_top == 64.0)
	continue_button.pressed.emit()
	await process_frame
	check("continue dismisses takeover",
		scene._takeover_root == null)
	print("RESULT passes=%d fails=%d" % [passes, fails])
	quit(1 if fails > 0 else 0)
