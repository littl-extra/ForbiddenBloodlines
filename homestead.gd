extends Node2D
## Homestead screen, by hand. Tap a plot to do its next chore:
## till, sow wheat, water, harvest. Queue the mill and oven,
## collect eggs, advance the clock. Workers take these chores
## over in the jobs slice; seasons stay off for v1.

const Homestead = preload("res://src/homestead.gd")

const TILE := 150.0
const ORIGIN := Vector2(60, 300)

var farm = Homestead.new()
var _message := "Tap a plot: till, sow, water, harvest."


func _ready() -> void:
	_button("Mill wheat", Vector2(40, 980), func() -> void:
		_message = "Milling." if farm.queue_recipe("flour") else "No wheat to mill."
		queue_redraw())
	_button("Bake bread", Vector2(270, 980), func() -> void:
		_message = "Baking." if farm.queue_recipe("bread") else "No flour to bake."
		queue_redraw())
	_button("Omelet", Vector2(500, 980), func() -> void:
		_message = "Cooking." if farm.queue_recipe("omelet") else "Needs 2 eggs."
		queue_redraw())
	_button("Eggs", Vector2(40, 1070), func() -> void:
		_message = "Collected %d eggs." % farm.collect_eggs()
		queue_redraw())
	_button("+1 hour", Vector2(270, 1070), func() -> void:
		farm.advance(30.0)
		_message = "An hour passes."
		queue_redraw())
	_button("End day", Vector2(500, 1070), func() -> void:
		var left: float = 720.0 - farm.clock.seconds_into_day
		farm.advance(left)
		_message = "Day %d. Crops and stations ran." % farm.clock.day
		queue_redraw())
	_button("Battle", Vector2(500, 1160), func() -> void:
		get_tree().change_scene_to_file("res://main.tscn"))


func _button(text: String, pos: Vector2, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = Vector2(180, 72)
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(on_press)
	add_child(button)
	return button


func _input(event: InputEvent) -> void:
	var pressed := false
	var at := Vector2.ZERO
	if event is InputEventMouseButton and event.pressed:
		pressed = true
		at = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pressed = true
		at = event.position
	if not pressed:
		return
	var cell := ((at - ORIGIN) / TILE).floor()
	if cell.x >= 0 and cell.x < 4 and cell.y >= 0 and cell.y < 4:
		var index := int(cell.y) * 4 + int(cell.x)
		var did := farm.tend(index)
		_message = "Plot %d: %s." % [index + 1, did] if did != "" else "Plot %d needs time or seed." % (index + 1)
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, 720, 1280), Color(0.09, 0.11, 0.08))
	draw_string(font, Vector2(40, 70), "Homestead", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color.WHITE)
	draw_string(font, Vector2(40, 120),
		"Day %d, %d%% through. Seasons off." % [farm.clock.day, int(farm.clock.fraction() * 100.0)],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.78, 0.82, 0.75))
	draw_string(font, Vector2(40, 165),
		"Seed %d  Wheat %d  Flour %d  Bread %d  Eggs %d" % [
			farm.count("wheat_seed"), farm.count("wheat"), farm.count("flour"),
			farm.count("bread"), farm.count("egg")],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
	draw_string(font, Vector2(40, 210),
		"Mill queue %d   Oven queue %d   Meals %d" % [
			farm.station_queue("mill"), farm.station_queue("oven"), farm.meals_available()],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.78, 0.82, 0.75))
	draw_string(font, Vector2(40, 260), _message, HORIZONTAL_ALIGNMENT_LEFT, 640, 26, Color(1.0, 0.88, 0.55))
	for i in range(farm.plots.size()):
		var plot: Dictionary = farm.plots[i]
		var pos := ORIGIN + Vector2(i % 4, i / 4) * TILE
		var rect := Rect2(pos, Vector2(TILE - 8, TILE - 8))
		var color := Color(0.30, 0.22, 0.14)
		match String(plot["state"]):
			"tilled":
				color = Color(0.38, 0.27, 0.16)
			"growing":
				color = Color(0.25, 0.45, 0.22) if bool(plot["watered"]) else Color(0.35, 0.42, 0.20)
			"ready":
				color = Color(0.85, 0.70, 0.25)
		draw_rect(rect, color)
		var label := String(plot["state"])
		if plot["state"] == "growing":
			label = "%s %d%%" % [plot["crop"], int(100.0 * float(plot["growth"]) / 720.0)]
		elif plot["state"] == "ready":
			label = "%s ready" % plot["crop"]
		draw_string(font, pos + Vector2(10, 34), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)
	var eggs_waiting := 0
	for hen in farm.hens:
		eggs_waiting += int(hen["eggs_waiting"])
	draw_string(font, Vector2(40, 950), "Hens: %d, eggs waiting: %d" % [farm.hens.size(), eggs_waiting],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.85, 0.87, 0.80))
