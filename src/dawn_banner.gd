extends RefCounted
## Dawn banner gate: what the center-screen banner says when a
## new day starts, after the night report is dismissed. A raid
## outranks the objective, because a raided node buried in
## report text is a consequence a new player can miss; the
## objective restates where the day points. Pure: scenes feed
## it the real day, the real raided names, and the real
## objective text, and the hud_kit banner only draws it.
## Day 1 never banners: the title flow already opened it.


## Node ids from an end_day result, in words. Unknown ids are
## dropped, never shown raw; duplicates speak once, in the
## order the night took them.
static func raided_names(nodes: Array, raided_ids: Array) -> Array:
	var by_id := {}
	for node in nodes:
		if node is Dictionary and node.has("id") and node.has("name"):
			by_id[String(node["id"])] = String(node["name"])
	var names: Array = []
	for nid in raided_ids:
		var name := String(by_id.get(String(nid), ""))
		if name != "" and not names.has(name):
			names.append(name)
	return names


## {text, subtitle, seconds}, or {} when no banner should
## show. A raid holds the screen longer than a plain dawn.
static func spec(day: int, raided: Array,
		objective_text: String) -> Dictionary:
	if day < 2:
		return {}
	var names: Array = []
	for entry in raided:
		var name := String(entry).strip_edges()
		if name != "" and not names.has(name):
			names.append(name)
	if not names.is_empty():
		var verb := "was" if names.size() == 1 else "were"
		return {
			"text": "Day %d" % day,
			"subtitle": "%s %s raided in the night. Win it back."
				% [", ".join(names), verb],
			"seconds": 3.2,
		}
	var subtitle := objective_text.strip_edges()
	if subtitle.begins_with("Objective: "):
		subtitle = subtitle.trim_prefix("Objective: ")
	return {
		"text": "Day %d" % day,
		"subtitle": subtitle,
		"seconds": 2.4,
	}
