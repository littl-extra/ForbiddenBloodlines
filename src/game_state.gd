extends Node
## The empire in one place: one roster, one inventory, one day.
## Expedition, homestead and fusion lab all read and write this
## state, so a capture on the map can work the farm that evening
## and fuse when its bond is full. Saved as JSON; Vector2i values
## travel as [x, y] pairs.

const Expedition = preload("res://src/expedition.gd")
const Homestead = preload("res://src/homestead.gd")
const Fusion = preload("res://src/fusion.gd")
const Bloodlines = preload("res://src/bloodlines.gd")

const SAVE_PATH := "user://forbidden_bloodlines_save.json"

var expedition = null
var homestead = null
var codex: Array = []
var pending_battle: Dictionary = {} # node_id, units, levels
var inventory: Dictionary = {}


func _ready() -> void:
	if not load_game():
		new_game()


func new_game(seed_value: int = 20261224) -> void:
	expedition = Expedition.new(seed_value)
	homestead = Homestead.new(seed_value)
	codex = []
	# One shared inventory object: farm meals, node yields, nets,
	# cores and catalysts all live in the same pantry.
	inventory = {}
	for source in [homestead.inventory, expedition.inventory]:
		for item in source:
			inventory[item] = int(inventory.get(item, 0)) + int(source[item])
	homestead.inventory = inventory
	expedition.inventory = inventory


## The guided path for a new player: one objective at a time,
## read off real state, never a script that can desync.
## One stage read for both the objective words and the map
## marker, so the gold ring can never point somewhere the
## text does not mean.
func _objective_stage() -> String:
	if expedition == null:
		return ""
	var roster_size: int = expedition.roster.size()
	var claimed := 0
	var strongholds := 0
	for node in expedition.nodes:
		if node["kind"] in ["farmstead", "sawmill", "mine"] and bool(node["claimed"]):
			claimed += 1
		if node["kind"] == "stronghold" and bool(node["claimed"]):
			strongholds += 1
	var marching := 0
	for creature in expedition.roster:
		if String(creature.get("assignment", "squad")) == "squad" and int(creature.get("ko_days", 0)) <= 0:
			marching += 1
	if marching == 0:
		return "recall"
	if expedition.move_left <= 0:
		return "end_day"
	if roster_size <= 3 and codex.is_empty() and int(inventory.get("net", 0)) <= 0 and expedition.day > 1:
		return "craft_net"
	if roster_size <= 3 and codex.is_empty():
		return "capture"
	if claimed == 0:
		return "claim_farmstead"
	if claimed < 3:
		return "claim_production"
	if strongholds == 0:
		return "bond_fuse"
	if strongholds == 1:
		return "stronghold_last"
	if expedition.ascension_wins == 0:
		return "spire"
	return "ascension"


func objective() -> String:
	match _objective_stage():
		"recall":
			return "Objective: nobody can march. Recall workers on the Farm, or End Day to recover."
		"end_day":
			return "Objective: out of march today. End Day: everyone eats, tomorrow you march."
		"craft_net":
			return "Objective: craft a Net (1 wood, 1 fiber), then capture a wild creature."
		"capture":
			if expedition.day == 1:
				return "Objective: march to the Thorn Den and Fight. Stun a wild creature and Net it."
			return "Objective: capture a wild creature. Poise bar full means stunned; then Net."
		"claim_farmstead":
			return "Objective: claim the Old Farmstead. It pays fiber and seed every day."
		"claim_production":
			return "Objective: claim the Sawmill and Crag Mine. Production feeds fusion."
		"bond_fuse":
			return "Objective: grow bond with favorite meals, fuse a chimera, then take a stronghold."
		"stronghold_last":
			return "Objective: one stronghold left. Take it and the Spire opens."
		"spire":
			return "Objective: the Astral Spire. Overthrow the Warlord."
		"ascension":
			return "Objective: Ascension %d. The Spire adapts. Fuse stranger." % (expedition.ascension_wins + 1)
	return ""


## The node the objective points at, or "" when the next step
## is not a place (End Day, recall, bond and fuse). Capture
## points at the nearest live den; day one names the Thorn
## Den in words, so the ring stands there too.
func objective_target() -> String:
	match _objective_stage():
		"capture", "craft_net":
			var best := ""
			var best_cost := 1 << 30
			for node in expedition.nodes:
				if String(node["kind"]) != "den" or int(node["respawn_days"]) > 0:
					continue
				if expedition.day == 1 and String(node["id"]) == "den_briar":
					return "den_briar"
				var cost: int = expedition.path_cost(node["pos"])
				if cost < best_cost:
					best_cost = cost
					best = String(node["id"])
			return best
		"claim_farmstead":
			return "farmstead"
		"claim_production":
			for node_id in ["sawmill", "mine"]:
				if not bool(expedition.node_by_id(node_id)["claimed"]):
					return node_id
			return ""
		"stronghold_last":
			for node in expedition.nodes:
				if String(node["kind"]) == "stronghold" and not bool(node["claimed"]):
					return String(node["id"])
			return ""
		"spire", "ascension":
			return "spire"
	return ""


func roster() -> Array:
	return expedition.roster


## One creature's honest state, in words a new player reads at
## a glance. Knocked out outranks assignment: a KO creature is
## not marching or working, whatever its assignment says.
static func state_word(creature: Dictionary) -> String:
	if int(creature.get("ko_days", 0)) > 0:
		return "knocked out, wakes tomorrow"
	var word := "marching"
	if String(creature.get("assignment", "squad")) == "working":
		var job := String(creature.get("assigned_job", ""))
		word = "working the " + job if job != "" else "working"
	if bool(creature.get("hungry", false)):
		word += ", hungry"
	return word


## The map status line: real counts, only the states that
## exist right now. Never "marching and working" over a roster
## that is knocked out or idle.
func roster_summary() -> String:
	var marching := 0
	var working := 0
	var knocked_out := 0
	var hungry := 0
	for creature in roster():
		if int(creature.get("ko_days", 0)) > 0:
			knocked_out += 1
		elif String(creature.get("assignment", "squad")) == "working":
			working += 1
		else:
			marching += 1
		if bool(creature.get("hungry", false)):
			hungry += 1
	var parts: Array = []
	if marching > 0:
		parts.append("%d marching" % marching)
	if working > 0:
		parts.append("%d working" % working)
	if knocked_out > 0:
		parts.append("%d knocked out" % knocked_out)
	if hungry > 0:
		parts.append("%d hungry" % hungry)
	if parts.is_empty():
		return "No creatures yet. Capture one."
	return "Roster: " + ", ".join(parts) + "."


## Assign a roster creature to work. A creature is either
## marching or working.
func assign_to_work(creature_id: String, job: String = "") -> bool:
	for creature in roster():
		if creature["id"] == creature_id:
			return homestead.assign_worker(creature, job)
	return false


func assign_to_squad(creature_id: String) -> bool:
	homestead.unassign_worker(creature_id)
	for creature in roster():
		if creature["id"] == creature_id:
			creature["assignment"] = "squad"
			return true
	return false


## End of day across the empire: nodes pay, dens respawn, the
## farm runs its clock, everyone eats, bond grows on favorites.
func end_day() -> Dictionary:
	var expedition_result: Dictionary = expedition.end_day()
	var left: float = 720.0 - homestead.clock.seconds_into_day
	homestead.advance(left)
	var feeding: Dictionary = homestead.feed_day(roster())
	save_game()
	return {"expedition": expedition_result, "feeding": feeding,
		"day": expedition.day,
		"report": night_report(expedition_result, feeding)}


## The first night is a report card, not counts: who ate a
## favorite and bonded, who went hungry, what the nodes paid,
## what was raided, which dens refilled, who woke up.
func night_report(exp: Dictionary, feeding: Dictionary) -> String:
	var lines: Array = ["Night report, day %d" % int(exp.get("day", expedition.day))]
	var names := {}
	for creature in roster():
		names[String(creature["id"])] = String(creature.get("name", creature["id"]))
	for cid in feeding.get("bonded", []):
		var meal := ""
		for creature in roster():
			if String(creature["id"]) == String(cid):
				meal = String(Bloodlines.FAVORITE_MEAL.get(
					creature.get("dominant", ""), "")).replace("_", " ")
		lines.append("%s ate a favorite (%s). Bond +1." % [names.get(String(cid), cid), meal])
	var plain: Array = []
	for cid in feeding.get("fed", []):
		if not feeding.get("bonded", []).has(cid):
			plain.append(String(names.get(String(cid), cid)))
	if not plain.is_empty():
		lines.append("Ate plain: %s." % ", ".join(plain))
	for cid in feeding.get("hungry", []):
		lines.append("%s went hungry. Slower until fed." % names.get(String(cid), cid))
	var yields: Dictionary = exp.get("yields", {})
	if yields.is_empty():
		lines.append("Nodes paid nothing. Claim the farmstead, sawmill and mine.")
	else:
		var parts: Array = []
		for item in yields:
			parts.append("%d %s" % [int(yields[item]), String(item).replace("_", " ")])
		lines.append("Nodes paid: %s." % ", ".join(parts))
	for nid in exp.get("raided", []):
		lines.append("%s was raided. Win it back to restart production." % _node_name(String(nid)))
	for nid in exp.get("respawned", []):
		lines.append("Wild creatures returned to %s." % _node_name(String(nid)))
	for cid in exp.get("woke", []):
		lines.append("%s woke up and can march again." % names.get(String(cid), cid))
	return "\n".join(lines)


func _node_name(node_id: String) -> String:
	for node in expedition.nodes:
		if String(node["id"]) == node_id:
			return String(node["name"])
	return node_id


## Fuse two roster creatures. Costs come out of the shared
## pantry; parents stay in the codex; the child joins the roster.
func fuse(a_id: String, b_id: String, opts: Dictionary = {}) -> Dictionary:
	var a: Dictionary = {}
	var b: Dictionary = {}
	for creature in roster():
		if creature["id"] == a_id:
			a = creature
		if creature["id"] == b_id:
			b = creature
	if a.is_empty() or b.is_empty():
		return {"ok": false, "errors": ["both parents must be on the roster"]}
	var staffed: Array = []
	for worker in homestead.workers:
		if worker["id"] != a_id and worker["id"] != b_id:
			staffed.append(String(worker.get("assigned_job", "")))
	var preview_opts := opts.duplicate()
	preview_opts["roster_size"] = roster().size()
	preview_opts["inventory"] = inventory
	preview_opts["staffed_jobs"] = staffed
	var preview := Fusion.preview(a, b, preview_opts)
	if not bool(preview["ok"]):
		return preview
	# Working parents leave their posts before confirming.
	homestead.unassign_worker(a_id)
	homestead.unassign_worker(b_id)
	var done := Fusion.confirm(roster(), inventory, preview)
	if bool(done["ok"]):
		expedition.roster = done["roster"]
		codex.append_array(done["codex"])
		save_game()
	return done


# --- save and load -------------------------------------------------

func _encode(value: Variant) -> Variant:
	if value is Vector2i:
		return {"__v2i": [value.x, value.y]}
	if value is Dictionary:
		var out := {}
		for key in value:
			out[key] = _encode(value[key])
		return out
	if value is Array:
		var out: Array = []
		for item in value:
			out.append(_encode(item))
		return out
	return value


func _decode(value: Variant) -> Variant:
	if value is Dictionary:
		if value.has("__v2i"):
			var pair: Array = value["__v2i"]
			return Vector2i(int(pair[0]), int(pair[1]))
		var out := {}
		for key in value:
			out[key] = _decode(value[key])
		return out
	if value is Array:
		var out: Array = []
		for item in value:
			out.append(_decode(item))
		return out
	return value


## Leaving for the title always saves first, so Continue on
## the title screen picks up exactly where the player left.
func return_to_title(tree, path: String = SAVE_PATH) -> bool:
	var saved := save_game(path)
	tree.change_scene_to_file("res://title.tscn")
	return saved


func save_game(path: String = SAVE_PATH) -> bool:
	var data := {
		"version": 1,
		"inventory": inventory,
		"codex": _encode(codex),
		"expedition": {
			"day": expedition.day,
			"warband_pos": _encode(expedition.warband_pos),
			"move_left": expedition.move_left,
			"roster": _encode(expedition.roster),
			"nodes": _encode(expedition.nodes),
			"ascension_wins": expedition.ascension_wins,
			"explored": expedition.explored,
		},
		"homestead": {
			"plots": _encode(homestead.plots),
			"hens": _encode(homestead.hens),
			"stations": _encode(homestead.stations),
			"day": homestead.clock.day,
			"seconds_into_day": homestead.clock.seconds_into_day,
		},
	}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	return true


func load_game(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary) or int(parsed.get("version", 0)) != 1:
		return false
	new_game()
	inventory = parsed["inventory"]
	homestead.inventory = inventory
	expedition.inventory = inventory
	codex = _decode(parsed["codex"])
	var saved_exp: Dictionary = parsed["expedition"]
	expedition.day = int(saved_exp["day"])
	expedition.warband_pos = _decode(saved_exp["warband_pos"])
	expedition.move_left = int(saved_exp["move_left"])
	expedition.roster = _decode(saved_exp["roster"])
	expedition.nodes = _decode(saved_exp["nodes"])
	expedition.ascension_wins = int(saved_exp["ascension_wins"])
	expedition.explored = saved_exp.get("explored", {})
	var saved_farm: Dictionary = parsed["homestead"]
	homestead.plots = _decode(saved_farm["plots"])
	homestead.hens = _decode(saved_farm["hens"])
	homestead.stations = _decode(saved_farm["stations"])
	homestead.clock.day = int(saved_farm["day"])
	homestead.clock.seconds_into_day = float(saved_farm["seconds_into_day"])
	# Workers rejoin their posts from roster assignments.
	homestead.workers = []
	for creature in roster():
		if String(creature.get("assignment", "")) == "working":
			homestead.assign_worker(creature, String(creature.get("assigned_job", "")))
	return true
