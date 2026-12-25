class_name RecipePanel
extends PanelContainer
## Generic recipe list + detail panel: data in, signals out.
##
##   var panel = RecipePanel.install(self, {"title": "Recipes"})
##   panel.craft_requested.connect(_on_craft_requested)
##   panel.set_recipes([
##       {"id": "plank", "title": "Plank",
##        "inputs": [{"label": "Wood", "have": 5, "need": 2}],
##        "output_label": "1 Plank", "station": "Bench", "time": 4}])
##
## Recipe dictionaries: {id, title, description,
## inputs: [{label, have, need}], output_label, can_craft,
## station, time}. Every field is optional; malformed entries
## are skipped or repaired, never fatal. An input may also be a
## plain string label (have 0, need 1).
##
## Craftability: a recipe can craft when every input has
## have >= need. An explicit "can_craft": false always blocks;
## "can_craft": true never overrides missing materials. The
## panel only emits craft_requested; the host owns inventories
## and applies the result, then calls set_recipes again with
## fresh have-counts.

signal craft_requested(id: String)
signal recipe_selected(id: String)
signal closed

const COLOR_READY := Color(0.35, 0.85, 0.45)
const COLOR_MISSING := Color(1.00, 0.42, 0.38)
const COLOR_MUTED := Color(0.68, 0.74, 0.82)

var title_text := "Recipes"
var craftable_only := false
var search_text := ""

var _recipes: Array = []
var _selected_id := ""
var _title_label: Label
var _search_edit: LineEdit
var _craftable_check: CheckBox
var _list_box: VBoxContainer
var _detail_title: Label
var _detail_desc: Label
var _detail_meta: Label
var _detail_output: Label
var _detail_inputs: VBoxContainer
var _craft_button: Button


func _init(opts: Dictionary = {}) -> void:
	if opts != null and opts.has("title"):
		title_text = str(opts["title"])
	_build()
	if opts != null:
		configure(opts)


## One-line install: create, configure, add to parent, return it.
## A null parent returns an unparented panel the caller can add.
static func install(parent: Node, opts: Dictionary = {}) -> Variant:
	var panel: Variant = new(opts)
	if parent != null:
		parent.add_child(panel)
	return panel


## Options: title, craftable_only, search / search_text.
func configure(opts: Dictionary) -> void:
	if opts == null:
		return
	if opts.has("title"):
		title_text = str(opts["title"])
		if _title_label != null:
			_title_label.text = title_text
	if opts.has("craftable_only"):
		craftable_only = bool(opts["craftable_only"])
		if _craftable_check != null:
			_craftable_check.set_pressed_no_signal(craftable_only)
	if opts.has("search"):
		search_text = str(opts["search"])
	if opts.has("search_text"):
		search_text = str(opts["search_text"])
	if _search_edit != null and _search_edit.text != search_text:
		_search_edit.text = search_text
	_refresh()


## Replace the recipe set and show the panel. The previous
## selection is kept when it still exists, otherwise the first
## visible recipe is shown in the detail pane (no signal).
## Returns how many recipes were accepted.
func set_recipes(recipes: Array, opts: Dictionary = {}) -> int:
	_recipes = normalize_recipes(recipes)
	if find_recipe(_selected_id).is_empty():
		_selected_id = ""
	configure(opts)
	if _selected_id == "":
		var visible_list := filtered_recipes()
		if not visible_list.is_empty():
			_selected_id = str(visible_list[0]["id"])
	visible = true
	_refresh()
	return _recipes.size()


## Alias that reads well when opening the panel.
func show_recipes(recipes: Array, opts: Dictionary = {}) -> int:
	return set_recipes(recipes, opts)


## Hide the panel and emit closed.
func close() -> void:
	visible = false
	closed.emit()


func get_recipes() -> Array:
	return _recipes.duplicate(true)


func recipe_count() -> int:
	return _recipes.size()


func find_recipe(id: String) -> Dictionary:
	for recipe in _recipes:
		if str(recipe["id"]) == id:
			return recipe.duplicate(true)
	return {}


func selected_id() -> String:
	return _selected_id


func get_selected() -> Dictionary:
	return find_recipe(_selected_id)


## Select a recipe: updates the detail pane and emits
## recipe_selected. Unknown ids fail quietly.
func select_recipe(id: String) -> bool:
	if find_recipe(id).is_empty():
		return false
	_selected_id = id
	_refresh()
	recipe_selected.emit(id)
	return true


## Ask to craft a recipe (the selected one when id is empty).
## Only emits when the recipe is actually craftable.
func request_craft(id: String = "") -> bool:
	var target := id if id != "" else _selected_id
	var recipe := find_recipe(target)
	if recipe.is_empty() or not can_craft_recipe(recipe):
		return false
	craft_requested.emit(target)
	return true


# --- Filtering ------------------------------------------------------

func set_craftable_only(enabled: bool) -> void:
	craftable_only = enabled
	if _craftable_check != null:
		_craftable_check.set_pressed_no_signal(enabled)
	_refresh()


func is_craftable_only() -> bool:
	return craftable_only


func set_search_text(text: String) -> void:
	search_text = text
	if _search_edit != null and _search_edit.text != text:
		_search_edit.text = text
	_refresh()


func get_search_text() -> String:
	return search_text


func clear_filters() -> void:
	craftable_only = false
	search_text = ""
	if _craftable_check != null:
		_craftable_check.set_pressed_no_signal(false)
	if _search_edit != null:
		_search_edit.text = ""
	_refresh()


## Recipes passing the current search + craftable filters.
func filtered_recipes() -> Array:
	var out: Array = []
	for recipe in _recipes:
		if recipe_matches(recipe, search_text, craftable_only):
			out.append(recipe.duplicate(true))
	return out


## One filter predicate, usable standalone: search matches id,
## title, description, output, and station, case-insensitively.
static func recipe_matches(recipe: Dictionary, search: String,
		only_craftable: bool) -> bool:
	if only_craftable and not can_craft_recipe(recipe):
		return false
	var needle := search.strip_edges().to_lower()
	if needle == "":
		return true
	for field in ["id", "title", "description", "output_label",
			"station"]:
		if str(recipe.get(field, "")).to_lower().contains(needle):
			return true
	for input_entry in recipe.get("inputs", []):
		if input_entry is Dictionary and str(
				input_entry.get("label", "")).to_lower().contains(needle):
			return true
	return false


# --- Static data helpers --------------------------------------------

## Repair one input entry. Strings become {label, have 0, need 1};
## anything else unusable returns {}.
static func normalize_input(raw: Variant) -> Dictionary:
	if raw is String:
		var label := (raw as String).strip_edges()
		if label == "":
			return {}
		return {"label": label, "have": 0, "need": 1, "missing": 1}
	if not (raw is Dictionary):
		return {}
	var label := str(raw.get("label", raw.get("id", ""))).strip_edges()
	if label == "":
		label = "Material"
	var have := maxi(0, int(raw.get("have", 0)))
	var need := maxi(0, int(raw.get("need", 1)))
	return {"label": label, "have": have, "need": need,
		"missing": maxi(0, need - have)}


## Repair one recipe. Returns {} for non-dictionaries.
## The normalized form always carries inputs with missing
## counts and a resolved can_craft flag.
static func normalize_recipe(raw: Variant, index: int = 0) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var id := str(raw.get("id", "")).strip_edges()
	if id == "":
		id = "recipe_%d" % (index + 1)
	var title := str(raw.get("title", "")).strip_edges()
	if title == "":
		title = id
	var inputs: Array = []
	var raw_inputs: Variant = raw.get("inputs", [])
	if raw_inputs is Array:
		for entry in raw_inputs:
			var input_entry := normalize_input(entry)
			if not input_entry.is_empty():
				inputs.append(input_entry)
	var recipe := {
		"id": id,
		"title": title,
		"description": str(raw.get("description", "")),
		"inputs": inputs,
		"output_label": str(raw.get("output_label", "")),
		"station": str(raw.get("station", "")),
		"time": raw.get("time", ""),
		"can_craft": true,
	}
	# Explicit false blocks; explicit true cannot conjure materials.
	if raw.has("can_craft") and not bool(raw["can_craft"]):
		recipe["can_craft"] = false
	elif not missing_inputs(recipe).is_empty():
		recipe["can_craft"] = false
	return recipe


## Normalize a whole list; duplicate ids get "_2", "_3", ...
static func normalize_recipes(raw_list: Variant) -> Array:
	var out: Array = []
	if not (raw_list is Array):
		return out
	var seen := {}
	for i in raw_list.size():
		var recipe := normalize_recipe(raw_list[i], i)
		if recipe.is_empty():
			continue
		var base_id := str(recipe["id"])
		var id := base_id
		var suffix := 2
		while seen.has(id):
			id = "%s_%d" % [base_id, suffix]
			suffix += 1
		seen[id] = true
		recipe["id"] = id
		out.append(recipe)
	return out


## Inputs that are short, each {label, have, need, missing}.
## Accepts raw or normalized recipes.
static func missing_inputs(recipe: Dictionary) -> Array:
	var out: Array = []
	var raw_inputs: Variant = recipe.get("inputs", [])
	if raw_inputs is Array:
		for entry in raw_inputs:
			var input_entry := normalize_input(entry)
			if not input_entry.is_empty() \
					and int(input_entry["missing"]) > 0:
				out.append(input_entry)
	return out


static func can_craft_recipe(recipe: Dictionary) -> bool:
	if recipe.is_empty():
		return false
	if recipe.has("can_craft") and not bool(recipe["can_craft"]):
		return false
	return missing_inputs(recipe).is_empty()


## Human time label: numbers read as seconds, strings pass through.
static func time_label(value: Variant) -> String:
	if value is int or value is float:
		var seconds := float(value)
		if seconds <= 0.0:
			return ""
		if is_equal_approx(seconds, roundf(seconds)):
			return "%ds" % int(roundf(seconds))
		return "%.1fs" % seconds
	return str(value).strip_edges()


# --- UI construction ------------------------------------------------

func _build() -> void:
	custom_minimum_size = Vector2(640, 420)
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 10)
	add_child(root_box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_box.add_child(header)

	_title_label = Label.new()
	_title_label.text = title_text
	_title_label.add_theme_font_size_override("font_size", 24)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_label)

	var close_button := Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(90, 44)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 12)
	root_box.add_child(filter_row)

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "Search recipes"
	_search_edit.custom_minimum_size = Vector2(0, 44)
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.text_changed.connect(set_search_text)
	filter_row.add_child(_search_edit)

	_craftable_check = CheckBox.new()
	_craftable_check.text = "Craftable only"
	_craftable_check.custom_minimum_size = Vector2(0, 44)
	_craftable_check.toggled.connect(set_craftable_only)
	filter_row.add_child(_craftable_check)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(body)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(240, 0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override("separation", 6)
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list_box)

	var detail := VBoxContainer.new()
	detail.add_theme_constant_override("separation", 8)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(detail)

	_detail_title = Label.new()
	_detail_title.add_theme_font_size_override("font_size", 21)
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(_detail_title)

	_detail_desc = Label.new()
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(_detail_desc)

	_detail_meta = Label.new()
	_detail_meta.add_theme_color_override("font_color", COLOR_MUTED)
	detail.add_child(_detail_meta)

	_detail_output = Label.new()
	_detail_output.add_theme_color_override("font_color", COLOR_READY)
	detail.add_child(_detail_output)

	_detail_inputs = VBoxContainer.new()
	_detail_inputs.add_theme_constant_override("separation", 4)
	_detail_inputs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(_detail_inputs)

	_craft_button = Button.new()
	_craft_button.text = "Craft"
	_craft_button.custom_minimum_size = Vector2(0, 48)
	_craft_button.pressed.connect(func() -> void: request_craft())
	detail.add_child(_craft_button)


func _refresh() -> void:
	if _list_box == null:
		return
	for child in _list_box.get_children():
		_list_box.remove_child(child)
		child.queue_free()
	var visible_list := filtered_recipes()
	if visible_list.is_empty():
		var empty := Label.new()
		empty.text = "No recipes match."
		empty.add_theme_color_override("font_color", COLOR_MUTED)
		_list_box.add_child(empty)
	for recipe in visible_list:
		var ready := can_craft_recipe(recipe)
		var button := Button.new()
		button.text = str(recipe["title"]) + ("" if ready else " (missing)")
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(0, 44)
		button.toggle_mode = true
		button.set_pressed_no_signal(str(recipe["id"]) == _selected_id)
		button.set_meta("recipe_id", str(recipe["id"]))
		button.set_meta("can_craft", ready)
		button.add_theme_color_override("font_color",
			COLOR_READY if ready else COLOR_MISSING)
		button.pressed.connect(select_recipe.bind(str(recipe["id"])))
		_list_box.add_child(button)
	_refresh_detail()


func _refresh_detail() -> void:
	if _detail_title == null:
		return
	for child in _detail_inputs.get_children():
		_detail_inputs.remove_child(child)
		child.queue_free()
	var recipe := get_selected()
	if recipe.is_empty():
		_detail_title.text = "Select a recipe"
		_detail_desc.text = ""
		_detail_meta.text = ""
		_detail_output.text = ""
		_craft_button.disabled = true
		return
	_detail_title.text = str(recipe["title"])
	_detail_desc.text = str(recipe["description"])
	var meta_parts: Array = []
	if str(recipe["station"]) != "":
		meta_parts.append("Station: " + str(recipe["station"]))
	var time_text := time_label(recipe["time"])
	if time_text != "":
		meta_parts.append("Time: " + time_text)
	_detail_meta.text = "   ".join(meta_parts)
	_detail_output.text = ("Makes: " + str(recipe["output_label"])) \
		if str(recipe["output_label"]) != "" else ""
	var inputs: Array = recipe["inputs"]
	if inputs.is_empty():
		var none_label := Label.new()
		none_label.text = "No materials needed."
		none_label.add_theme_color_override("font_color", COLOR_MUTED)
		_detail_inputs.add_child(none_label)
	for entry in inputs:
		var missing := int(entry["missing"])
		var row := Label.new()
		row.text = "%s: %d / %d" % [str(entry["label"]),
			int(entry["have"]), int(entry["need"])]
		if missing > 0:
			row.text += "  (missing %d)" % missing
		row.add_theme_color_override("font_color",
			COLOR_MISSING if missing > 0 else COLOR_READY)
		row.set_meta("input_label", str(entry["label"]))
		row.set_meta("missing", missing)
		row.set_meta("is_missing", missing > 0)
		_detail_inputs.add_child(row)
	_craft_button.disabled = not can_craft_recipe(recipe)
	_craft_button.text = "Craft " + str(recipe["title"])
