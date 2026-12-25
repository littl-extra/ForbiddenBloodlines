extends SceneTree
## Alignment art law (Micheal, 2026-12-25): one
## creature start, you fight and net, farm fills the
## frame with no dead green, structures readable and
## fog honest. Pins the pure tables in
## src/player_avatar.gd, src/farm_buildings.gd, and
## src/map_structures.gd so the shapes cannot drift
## back into boxes and clutter.

const Avatar = preload("res://src/player_avatar.gd")
const Buildings = preload("res://src/farm_buildings.gd")
const Structures = preload("res://src/map_structures.gd")
const Dressing = preload("res://src/farm_dressing.gd")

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
	print("ALIGNART %d PASS %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)


func _run() -> void:
	# Avatar poses: legs oppose, arms counter-swing,
	# net arm winds back then whips past the shoulder.
	var walk := Avatar.pose_angles("walk", 0.25)
	check("walk legs oppose",
		signf(walk["LegL"].x) != signf(walk["LegR"].x)
		and absf(walk["LegL"].x) > 0.4)
	check("walk arms counter the legs",
		signf(walk["ArmL"].x) != signf(walk["LegL"].x))
	var walk_back := Avatar.pose_angles("walk", 0.75)
	check("walk swing reverses half a cycle on",
		signf(walk_back["LegL"].x) != signf(walk["LegL"].x))
	var fight := Avatar.pose_angles("fight")
	check("fight stance cocks the net arm back",
		fight["ArmR"].x > 0.5 and fight["ArmL"].x < -0.5)
	check("fight stance staggers the legs",
		signf(fight["LegL"].x) != signf(fight["LegR"].x))
	var windup := Avatar.pose_angles("net", 0.25)
	var release := Avatar.pose_angles("net", 0.6)
	check("net windup raises the throwing arm overhead",
		windup["ArmR"].x > 2.0)
	check("net release whips the arm forward",
		release["ArmR"].x < -1.2)
	check("net phase clamps past the follow through",
		Avatar.pose_angles("net", 4.0)["ArmR"].x
		== Avatar.pose_angles("net", 1.0)["ArmR"].x)
	check("unknown pose falls back to idle",
		Avatar.pose_angles("dance")["LegL"] == Vector3.ZERO)
	var poses_ok := true
	for pose_name in Avatar.POSES:
		if Avatar.pose_angles(pose_name).size() != 5:
			poses_ok = false
	check("every named pose answers angles", poses_ok)
	# Scales: farm world is x3, fight and map match the
	# creature bodies already standing there.
	check("farm avatar scale matches the x3 yard",
		Avatar.SCALES["farm"] > 2.5
		and Avatar.SCALES["farm"] < 3.1)
	check("fight avatar stands with 0.85 creatures",
		absf(Avatar.SCALES["fight"] - 0.85) < 0.001)
	check("map avatar leads the 0.68 warband file",
		Avatar.SCALES["map"] < 0.68
		and Avatar.SCALES["map"] > 0.5)
	check("front yaw turns the creator body per stage",
		Avatar.FRONT_YAW["farm"] == PI
		and Avatar.FRONT_YAW["fight"] == -PI / 2.0
		and Avatar.FRONT_YAW["map"] == -PI / 2.0)
	var data := Avatar.default_data()
	check("default look is indigo and gold, no bloodline hue",
		data["outfit"]["primary"] == "2e3a6e"
		and data["outfit"]["trim"] == "c79e4d")
	# Avatar build: real creator body, net prop, ring,
	# nameplate, joints posed. Built off-tree.
	var body: Node3D = Avatar.build("fight")
	check("avatar builds a creator body",
		body.get_node_or_null("CreatorBody/Rig") != null)
	check("coiled net rides the throwing arm",
		body.get_node_or_null(
			"CreatorBody/Rig/ArmR/CoiledNet") != null)
	check("gold ring and nameplate ride the wrapper",
		body.get_node_or_null("YouRing") != null
		and body.get_node_or_null("Nameplate") != null)
	body.set_pose("net")
	var arm_r: Node3D = body.get_node("CreatorBody/Rig/ArmR")
	check("set_pose net holds the release frame",
		arm_r.rotation.x < -1.2)
	body.set_state("ko")
	check("ko state falls the body",
		body.get_node("CreatorBody").rotation.x < -1.0)
	body.set_state("idle")
	check("idle state stands back up in fight stance",
		body.get_node("CreatorBody").rotation.x == 0.0)
	body.free()

	# Farm buildings: purposeful, lean, nothing on a
	# plot, every building named in the table.
	var pieces: Array = Buildings.pieces()
	var rects: Array = Dressing.plot_rects()
	check("building table is not empty", pieces.size() > 20)
	check("building table stays lean, under 45 pieces",
		pieces.size() < 45)
	var names := {}
	var all_purpose := true
	var touches_plot := false
	for piece in pieces:
		names[String(piece["name"])] = true
		if String(piece["purpose"]).length() < 12:
			all_purpose = false
		var pos: Vector3 = piece["pos"]
		var size: Vector3 = piece["size"]
		var foot := Rect2(pos.x - size.x * 0.5,
			pos.z - size.z * 0.5, size.x, size.z)
		for rect in rects:
			if foot.intersects(rect):
				touches_plot = true
	check("every building piece states its purpose",
		all_purpose)
	check("no building piece sits on a plot",
		not touches_plot)
	for needed in ["house_banner", "house_chimney",
			"coop_nest_box", "coop_run_rail_south",
			"mill_stone", "mill_chute", "oven_dome",
			"locked_sign_board", "locked_wood_log"]:
		check("building face carries " + needed,
			names.has(needed))

	# Map structures: every kind a distinct silhouette
	# inside one hex, fog gate honest, roles read.
	check("eight structure kinds pinned",
		Structures.KINDS.size() == 8)
	var heights := {}
	for kind in Structures.KINDS:
		var kind_pieces: Array = Structures.pieces(kind)
		check(kind + " has a built silhouette",
			kind_pieces.size() >= 4)
		var inside := true
		var purposes := true
		for piece in kind_pieces:
			var pos: Vector3 = piece["pos"]
			var size: Vector3 = piece["size"]
			if absf(pos.x) + size.x * 0.5 > 0.72 \
					or absf(pos.z) + size.z * 0.5 > 0.72:
				inside = false
			if String(piece["purpose"]).length() < 12:
				purposes = false
		check(kind + " stays inside its hex", inside)
		check(kind + " pieces state purposes", purposes)
		heights[kind] = Structures.height_of(kind)
	check("spire is the tallest thing on the map",
		heights["spire"] > heights["stronghold"]
		and heights["spire"] > 1.9)
	check("den is the lowest structure",
		heights["den"] < heights["homestead"]
		and heights["den"] < heights["cache"] + 0.2)
	check("stronghold towers over the farmstead",
		heights["stronghold"] > heights["farmstead"])
	var labels_ok := true
	for kind_name in Structures.KINDS:
		if Structures.label_height(kind_name) \
				<= Structures.height_of(kind_name):
			labels_ok = false
	check("label clears every silhouette", labels_ok)
	check("unknown kind builds nothing",
		Structures.pieces("castle").is_empty())
	# Fog truth table: explored shows, claimed shows,
	# unexplored unclaimed never shows, empty never.
	check("explored node shows its structure",
		Structures.structure_shown(
			{"kind": "den", "claimed": false}, true))
	check("claimed node is known through fog",
		Structures.structure_shown(
			{"kind": "sawmill", "claimed": true}, false))
	check("unexplored unclaimed node stays hidden",
		not Structures.structure_shown(
			{"kind": "stronghold", "claimed": false},
			false))
	check("empty node never shows",
		not Structures.structure_shown({}, true))
	check("cache glints only explored and untaken",
		Structures.cache_shown(true, false)
		and not Structures.cache_shown(false, false)
		and not Structures.cache_shown(true, true))
	# Roles: claimed gold, raided rose, locked spire dim.
	check("claimed trim is bright gold",
		Structures.role_color("trim", true, false, false)
		== Structures.role_color("trim", true, false, true)
		and Structures.role_color("trim", true, false,
			false) != Structures.role_color("trim", false,
			false, false))
	check("raided banner turns dawn rose",
		Structures.role_color("banner", true, true, false)
		!= Structures.role_color("banner", true, false,
			false))
	check("locked spire crystal is dimmer than unlocked",
		Structures.role_color("crystal", false, false,
			false).get_luminance()
		< Structures.role_color("crystal", false, false,
			true).get_luminance())
	check("unknown role answers white, never crashes",
		Structures.role_color("plaid", false, false, false)
		== Color.WHITE)
	# Build smoke: one structure off-tree, pieces land.
	var holder := Node3D.new()
	var built := Structures.build(holder, "stronghold",
		Vector3.ZERO, true, false, false)
	check("stronghold builds its full silhouette",
		built.get_child_count()
		== Structures.pieces("stronghold").size())
	holder.free()
	var farm_holder := Node3D.new()
	Buildings.build(farm_holder)
	check("farm buildings build every piece",
		farm_holder.get_child_count() == pieces.size())
	farm_holder.free()
