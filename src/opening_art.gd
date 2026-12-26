extends RefCounted
## Opening and takeover presentation (Micheal,
## 2026-12-26: Thorn Den closer in the opening frame,
## only fog, no resources, first surprise; farmstead
## takeover transition intuitive, rewards matter).
## Pure specs over core truth handed in by the scenes,
## plus the two Control builders the map wears: the
## objective card and the claimed-place seal panel.
##
## Truth law: this module invents no progression, no
## reward, no amount, no distance, and no ownership.
## Yield rows read the node yield table and say every
## day, because core pays them at End Day, not on the
## claim. Won-now rows read the resolve_battle rewards
## dictionary and only that. Manual and gear faces
## exist as painted icons with no core grant behind
## them yet, so they live in prep_faces(), labeled art
## prep, and never enter a reward row.
##
## Fog law: the objective guide (ring, beam, beacon,
## name, distance) is the one sanctioned show-through,
## the same truth the objective words and compass
## already speak. The structure, defenders, terrain,
## and caches under fog stay hidden. Nothing here
## names unexplored ground beyond the objective the
## game itself already named.

const Palette = preload("res://src/palette.gd")
const IconSet = preload("res://src/icon_set.gd")
const ButtonStyle = preload("res://src/button_style.gd")
const Bloodlines = preload("res://src/bloodlines.gd")

const STAMP_TIME := 0.46


## Plain item words. Core display names first, so a
## reward row never invents a second vocabulary.
static func item_label(item: String) -> String:
	match item:
		"wood":
			return "Wood"
		"fiber":
			return "Fiber"
		"stone":
			return "Stone"
	return Bloodlines.display_name(item)


static func _direction(delta: Vector2i) -> String:
	if delta == Vector2i.ZERO:
		return "here"
	var parts: Array = []
	if delta.y < 0:
		parts.append("north")
	elif delta.y > 0:
		parts.append("south")
	if delta.x > 0:
		parts.append("east")
	elif delta.x < 0:
		parts.append("west")
	return "-".join(parts)


## Objective card spec. Input is core truth: day,
## objective_id, objective_text, target_name, delta
## (target minus warband, hexes), distance (hex
## distance), explored_target, roster_size. The
## opening is day one, first capture still pending,
## Thorn Den the named objective. Camera framing is
## presentation only: blend the first frame toward
## the den and pull back a breath so home, road, fog
## edge, and gold beacon share one frame. The den
## itself does not move and its ground stays fogged.
static func objective_spec(input: Dictionary) -> Dictionary:
	var day := int(input.get("day", 1))
	var objective_id := String(input.get("objective_id", ""))
	var target_name := String(input.get("target_name", ""))
	var distance := int(input.get("distance", 0))
	var delta: Vector2i = input.get("delta", Vector2i.ZERO)
	var explored := bool(input.get("explored_target", false))
	var roster_size := int(input.get("roster_size", 1))
	var is_opening := day == 1 and objective_id == "den_briar" \
		and roster_size <= 1
	var headline := "Next step"
	if target_name != "":
		headline = ("First march: " if is_opening \
			else "Objective: ") + target_name
	var action := "No march needed for this step."
	if is_opening:
		action = "Tap beacon. Tap check."
	elif target_name != "":
		action = "Follow the gold beacon."
	var distance_text := ""
	if target_name != "" and distance > 0:
		distance_text = "%d hex %s" % [distance,
			_direction(delta)]
	elif target_name != "" and distance == 0:
		distance_text = "You are here"
	return {
		"is_opening": is_opening,
		"headline": headline,
		"action": action,
		"detail": String(input.get("objective_text", "")),
		"distance_text": distance_text,
		"icon": "icon_ui_objective",
		# Guide shows through fog; ground does not.
		"guide_shown": target_name != "",
		"structure_shown": explored,
		"camera_blend": 0.56 if is_opening else 0.0,
		"zoom_portrait": 1.38 if is_opening else 1.15,
		"zoom_landscape": 1.35 if is_opening else 1.15,
	}


## One reward or yield row, face plus plain words.
## Amount text carries the cadence honestly: won-now
## rows wear a plus, daily yield rows never do.
static func _row(item: String, amount: int,
		cadence: String) -> Dictionary:
	var plus := "+" if cadence == "won now" else ""
	return {
		"item": item,
		"amount": amount,
		"amount_text": "%s%d" % [plus, amount],
		"label": item_label(item),
		"cadence": cadence,
		"icon": IconSet.item_icon(item),
	}


## Takeover spec. Input is core truth: the node
## dictionary after resolve_battle, its rewards
## dictionary, captured names, and the next objective
## words. State words follow core: claimed and not
## raided is yours, claimed and raided was taken back,
## unclaimed is wild held. Junk node degrades to a
## plain claimed read with no invented rows.
static func takeover_spec(node: Dictionary,
		rewards: Dictionary, captured_names: Array,
		objective_text: String) -> Dictionary:
	var name_text := String(node.get("name", "This place"))
	var claimed := bool(node.get("claimed", false))
	var raided := bool(node.get("raided", false))
	var state := "wild"
	var stamp := "WILD HELD"
	var title := "%s is wild held" % name_text
	var state_line := "Win the fight to claim it."
	if claimed and raided:
		state = "raided"
		stamp = "RAIDED"
		title = "%s was raided" % name_text
		state_line = "It pays nothing until you win it back."
	elif claimed:
		state = "claimed"
		stamp = "CLAIMED"
		title = "%s is yours" % name_text
		state_line = "Your banner flies here now."
	var yield_rows: Array = []
	var yield_table: Dictionary = node.get("yield", {})
	for item in yield_table:
		var amount := int(yield_table[item])
		if amount > 0:
			yield_rows.append(_row(String(item), amount,
				"every day"))
	var reward_rows: Array = []
	for item in rewards:
		var amount := int(rewards[item])
		if amount > 0:
			reward_rows.append(_row(String(item), amount,
				"won now"))
	var captured: Array = []
	for entry in captured_names:
		var clean := String(entry).strip_edges()
		if clean != "" and not captured.has(clean):
			captured.append(clean)
	var next_text := objective_text.strip_edges()
	if next_text.begins_with("Objective: "):
		next_text = next_text.trim_prefix("Objective: ")
	return {
		"state": state,
		"stamp": stamp,
		"title": title,
		"state_line": state_line,
		"icon": IconSet.node_icon(
			String(node.get("kind", ""))),
		"yield_rows": yield_rows,
		"reward_rows": reward_rows,
		"captured": captured,
		"next_text": next_text,
		"button_text": "March on",
		# Core already paid won-now rewards into the
		# pantry; the button dismisses, it does not
		# collect a second time.
		"pantry_note": "Won rewards are already in your pantry." \
			if not reward_rows.is_empty() else "",
	}


## Painted manual, gear, and seal faces with no core
## grant behind them yet. Art prep only: claim is
## false on every row, the strip says so in words,
## and no live reward surface reads this table.
## Main owns the core tables that would earn a face
## a place in takeover_spec rows.
static func prep_faces() -> Array:
	return [
		{"id": "gambit_manual", "label": "Gambit manual",
			"icon": IconSet.gear_icon("gambit_manual"),
			"claim": false},
		{"id": "farm_manual", "label": "Farm manual",
			"icon": IconSet.gear_icon("farm_manual"),
			"claim": false},
		{"id": "cloak", "label": "Cloak",
			"icon": IconSet.gear_icon("cloak"),
			"claim": false},
		{"id": "satchel", "label": "Satchel",
			"icon": IconSet.gear_icon("satchel"),
			"claim": false},
		{"id": "heirloom_seal", "label": "Heirloom seal",
			"icon": IconSet.item_icon("heirloom_core"),
			"claim": false},
		{"id": "catalyst_seal", "label": "Catalyst seal",
			"icon": IconSet.item_icon("pristine_catalyst"),
			"claim": false},
	]


## Pure takeover arrival pose. The seal stamps in
## oversized and settles exact; sparkle pips flare
## once around it. Reduce motion rests exact from
## the first frame: the read stays, the dance goes.
static func pose(time: float, reduce_motion: bool) -> Dictionary:
	if reduce_motion or not is_finite(time) \
			or time >= STAMP_TIME:
		return {"scale": 1.0, "alpha": 1.0, "tilt": 0.0,
			"sparkle": 0.0}
	if time < 0.0:
		return {"scale": 1.22, "alpha": 0.0,
			"tilt": -0.05, "sparkle": 0.0}
	var k := time / STAMP_TIME
	var ease := 1.0 - pow(1.0 - k, 3.0)
	return {
		"scale": lerpf(1.22, 1.0, ease)
			- 0.02 * sin(k * PI) * k,
		"alpha": clampf(k * 2.6, 0.0, 1.0),
		"tilt": -0.05 * (1.0 - ease),
		"sparkle": sin(k * PI),
	}


static func _label(text: String, font: int,
		color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color",
		Palette.TEXT_SHADOW)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _icon_rect(icon_name: String, px: int) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = IconSet.texture(icon_name, px)
	rect.clip_contents = true
	rect.custom_minimum_size = Vector2(px, px)
	rect.size = Vector2(px, px)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Objective card: Indigo Dawn panel, objective face,
## headline, distance, core objective words, and the
## one next action. The caller owns placement and
## refresh; labels carry names so refresh and tests
## find them without walking positions.
static func build_objective_card() -> Panel:
	var card := Panel.new()
	card.name = "ObjectiveCard"
	var style := Palette.panel_style(0.88, Palette.BRIGHT_GOLD)
	style.set_corner_radius_all(16)
	card.add_theme_stylebox_override("panel", style)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := _icon_rect("icon_ui_objective", 52)
	icon.name = "ObjectiveCardIcon"
	icon.position = Vector2(16, 14)
	card.add_child(icon)
	var headline := _label("Next step", 30,
		Palette.BRIGHT_GOLD)
	headline.name = "ObjectiveHeadline"
	headline.position = Vector2(80, 8)
	headline.size = Vector2(456, 40)
	headline.text_overrun_behavior = \
		TextServer.OVERRUN_TRIM_ELLIPSIS
	card.add_child(headline)
	var distance := _label("", 24, Palette.CREAM)
	distance.name = "ObjectiveDistance"
	distance.position = Vector2(80, 48)
	distance.size = Vector2(168, 32)
	distance.add_theme_font_size_override("font_size", 22)
	card.add_child(distance)
	var action := _label("", 24, Palette.CREAM)
	action.name = "ObjectiveAction"
	action.position = Vector2(250, 48)
	action.size = Vector2(286, 32)
	action.add_theme_font_size_override("font_size", 22)
	action.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	action.text_overrun_behavior = \
		TextServer.OVERRUN_TRIM_ELLIPSIS
	card.add_child(action)
	return card


static func refresh_objective_card(card: Panel,
		spec: Dictionary) -> void:
	if card == null:
		return
	var headline := card.get_node_or_null(
		"ObjectiveHeadline") as Label
	if headline != null:
		headline.text = String(spec.get("headline", ""))
	var distance := card.get_node_or_null(
		"ObjectiveDistance") as Label
	if distance != null:
		distance.text = String(spec.get("distance_text", ""))
	var action := card.get_node_or_null(
		"ObjectiveAction") as Label
	if action != null:
		action.text = String(spec.get("action", ""))
	var icon := card.get_node_or_null(
		"ObjectiveCardIcon") as TextureRect
	if icon != null:
		icon.texture = IconSet.texture(
			String(spec.get("icon", "icon_ui_objective")), 52)


static func _group_card(heading: String, group_rows: Array,
		prefix: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = prefix + "Group"
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_label(heading, 22, Palette.BRIGHT_GOLD))
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(0,
		16 + group_rows.size() * 54)
	var style := Palette.panel_style(0.72)
	style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(panel)
	for i in range(group_rows.size()):
		var row: Dictionary = group_rows[i]
		var line := HBoxContainer.new()
		line.name = "%s_%s" % [prefix, String(row["item"])]
		line.position = Vector2(14, 8 + i * 54)
		line.size = Vector2(360, 48)
		line.add_theme_constant_override("separation", 8)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(line)
		line.add_child(_icon_rect(String(row["icon"]), 40))
		var amount := _label(String(row["amount_text"]),
			32, Palette.BRIGHT_GOLD)
		amount.name = "RowAmount"
		amount.custom_minimum_size = Vector2(42, 46)
		line.add_child(amount)
		var words := _label(String(row["label"]), 22,
			Palette.CREAM)
		words.name = "RowWords"
		line.add_child(words)
	return box


## Claimed-place seal panel. Dim eats taps so the
## march behind it waits; Continue dismisses. One
## panel, no clutter: seal and stamp, title, state,
## won-now rows, daily yield rows, captured names,
## next objective, one standard button. Sized for
## both orientations by center anchors plus the
## caller's fit rule.
static func build_takeover(spec: Dictionary,
		on_continue: Callable) -> Control:
	var root := Control.new()
	root.name = "TakeoverRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.name = "TakeoverDim"
	dim.color = Color(0.03, 0.03, 0.10, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := Panel.new()
	panel.name = "TakeoverPanel"
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -310
	panel.offset_top = -330
	panel.offset_right = 310
	panel.offset_bottom = 330
	var style := Palette.panel_style(0.97, Palette.BRIGHT_GOLD)
	style.set_corner_radius_all(20)
	style.set_border_width_all(3)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)
	# Seal: painted place face inside a gold ring,
	# stamp word across it at a tilt. Claimed gold,
	# raided rose, wild muted: state at a glance.
	var state := String(spec.get("state", "claimed"))
	var ring_color := Palette.BRIGHT_GOLD
	if state == "raided":
		ring_color = Palette.DAWN_ROSE
	elif state == "wild":
		ring_color = Palette.MUTED_CREAM
	var seal := Panel.new()
	seal.name = "TakeoverSeal"
	seal.position = Vector2(235, 18)
	seal.size = Vector2(150, 150)
	seal.pivot_offset = seal.size * 0.5
	var seal_style := StyleBoxFlat.new()
	seal_style.bg_color = Color(Palette.INDIGO_RAISED, 0.95)
	seal_style.border_color = ring_color
	seal_style.set_border_width_all(5)
	seal_style.set_corner_radius_all(84)
	seal.add_theme_stylebox_override("panel", seal_style)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(seal)
	var seal_icon := _icon_rect(String(spec["icon"]), 104)
	seal_icon.name = "TakeoverSealIcon"
	seal_icon.position = Vector2(23, 10)
	seal.add_child(seal_icon)
	var stamp := _label(String(spec["stamp"]), 30, ring_color)
	stamp.name = "TakeoverStamp"
	stamp.position = Vector2(-5, 104)
	stamp.size = Vector2(160, 40)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.rotation = -0.06
	stamp.pivot_offset = stamp.size * 0.5
	seal.add_child(stamp)
	for i in range(8):
		var pip := Panel.new()
		pip.name = "TakeoverSparkle%d" % i
		var angle := float(i) * TAU / 8.0 + 0.2
		pip.position = Vector2(310, 93) \
			+ Vector2(cos(angle), sin(angle)) * 104.0 \
			- Vector2(7, 7)
		pip.size = Vector2(14, 14)
		pip.rotation = PI / 4.0
		pip.pivot_offset = pip.size * 0.5
		var pip_style := StyleBoxFlat.new()
		pip_style.bg_color = Palette.SUN_GOLD
		pip_style.set_corner_radius_all(3)
		pip.add_theme_stylebox_override("panel", pip_style)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(pip)
	var title := _label(String(spec["title"]), 36,
		Palette.CREAM)
	title.name = "TakeoverTitle"
	title.position = Vector2(32, 178)
	title.size = Vector2(556, 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = \
		TextServer.OVERRUN_TRIM_ELLIPSIS
	panel.add_child(title)
	var state_line := _label(String(spec["state_line"]), 24,
		Palette.MUTED_CREAM)
	state_line.name = "TakeoverStateLine"
	state_line.position = Vector2(32, 224)
	state_line.size = Vector2(556, 34)
	state_line.horizontal_alignment = \
		HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(state_line)
	var rows := HBoxContainer.new()
	rows.name = "TakeoverRows"
	rows.position = Vector2(48, 264)
	rows.size = Vector2(524, 210)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override("separation", 20)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(rows)
	var reward_rows: Array = spec.get("reward_rows", [])
	var yield_rows: Array = spec.get("yield_rows", [])
	var groups: Array = []
	if not reward_rows.is_empty():
		groups.append(_group_card("Won now", reward_rows,
			"RewardRow"))
	if not yield_rows.is_empty():
		groups.append(_group_card("Pays every day",
			yield_rows, "YieldRow"))
	for group in groups:
		group.custom_minimum_size = Vector2(
			380 if groups.size() == 1 else 252, 0)
		rows.add_child(group)
	var captured: Array = spec.get("captured", [])
	if not captured.is_empty():
		var joined := _label("Joined you: %s" \
			% ", ".join(captured), 23, Palette.CREAM)
		joined.name = "TakeoverCaptured"
		joined.position = Vector2(32, 452)
		joined.size = Vector2(556, 32)
		joined.horizontal_alignment = \
			HORIZONTAL_ALIGNMENT_CENTER
		panel.add_child(joined)
	var pantry := _label(String(spec.get("pantry_note", "")),
		21, Palette.MUTED_CREAM)
	pantry.name = "TakeoverPantryNote"
	pantry.position = Vector2(32, 484)
	pantry.size = Vector2(556, 30)
	pantry.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(pantry)
	var next_text := String(spec.get("next_text", ""))
	var next_label := _label(("Next: " + next_text) \
		if next_text != "" else "", 23, Palette.BRIGHT_GOLD)
	next_label.name = "TakeoverNext"
	next_label.position = Vector2(48, 514)
	next_label.size = Vector2(524, 58)
	next_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next_label.horizontal_alignment = \
		HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(next_label)
	var button := ButtonStyle.apply(Button.new())
	button.name = "TakeoverContinue"
	button.text = String(spec.get("button_text", "March on"))
	button.position = Vector2(170, 588)
	button.size = Vector2(280, 64)
	button.add_theme_font_size_override("font_size", 28)
	IconSet.on_button(button, "icon_ui_march", 38)
	button.pressed.connect(on_continue)
	panel.add_child(button)
	return root


## Run the stamp arrival on a built takeover root.
## Reduce motion leaves every pose at rest exact.
static func play_takeover(root: Control,
		reduce_motion: bool) -> void:
	if root == null or not is_instance_valid(root):
		return
	var panel := root.get_node_or_null(
		"TakeoverPanel") as Panel
	var seal := root.get_node_or_null(
		"TakeoverPanel/TakeoverSeal") as Panel
	var first := pose(0.0, reduce_motion)
	if panel != null:
		panel.pivot_offset = panel.size * 0.5
		panel.modulate.a = float(first["alpha"])
	if seal != null:
		seal.scale = Vector2.ONE * float(first["scale"])
		seal.rotation = float(first["tilt"])
	if reduce_motion:
		return
	var tween := root.create_tween()
	tween.tween_method(func(elapsed: float) -> void:
		if not is_instance_valid(root):
			return
		var at := pose(elapsed, false)
		if panel != null and is_instance_valid(panel):
			panel.modulate.a = float(at["alpha"])
		if seal != null and is_instance_valid(seal):
			seal.scale = Vector2.ONE * float(at["scale"])
			seal.rotation = float(at["tilt"])
		for i in range(8):
			var pip := root.get_node_or_null(
				"TakeoverPanel/TakeoverSparkle%d" % i) \
				as Panel
			if pip != null:
				var flare := 0.4 + float(at["sparkle"])
				pip.scale = Vector2.ONE * flare
				pip.modulate.a = 0.25 \
					+ 0.75 * float(at["sparkle"]),
		0.0, STAMP_TIME, STAMP_TIME)


## Art prep strip for render review only. Says in
## plain words that these faces are not rewards yet,
## so a screenshot can never be read as a grant.
static func build_prep_strip() -> Panel:
	var panel := Panel.new()
	panel.name = "PrepStrip"
	panel.size = Vector2(620, 210)
	var style := Palette.panel_style(0.96)
	style.set_corner_radius_all(16)
	panel.add_theme_stylebox_override("panel", style)
	var heading := _label(
		"Art prep only. Not a reward yet.", 28,
		Palette.BRIGHT_GOLD)
	heading.name = "PrepHeading"
	heading.position = Vector2(24, 16)
	heading.size = Vector2(572, 40)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(heading)
	var faces := prep_faces()
	for i in range(faces.size()):
		var face: Dictionary = faces[i]
		var icon := _icon_rect(String(face["icon"]), 72)
		icon.name = "PrepFace_%s" % String(face["id"])
		icon.position = Vector2(28 + i * 98, 70)
		panel.add_child(icon)
		var words := _label(String(face["label"]), 16,
			Palette.CREAM)
		words.position = Vector2(2 + i * 98, 148)
		words.size = Vector2(96, 44)
		words.horizontal_alignment = \
			HORIZONTAL_ALIGNMENT_CENTER
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		panel.add_child(words)
	return panel
