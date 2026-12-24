extends Node2D
## Slice 1 auto-battle demo. Gambits drive every creature; this
## scene only draws src/battle.gd and offers pause, step, restart
## and a Keep toggle. Direct orders land with the expedition slice.

const Battle = preload("res://src/battle.gd")
const Creatures = preload("res://src/creatures.gd")

const TILE := 80.0
const ORIGIN := Vector2(40, 190)
const COLORS := {
	"kiln": Color(0.85, 0.35, 0.15),
	"briar": Color(0.30, 0.65, 0.30),
	"shell": Color(0.55, 0.50, 0.42),
	"fang": Color(0.45, 0.25, 0.55),
	"gale": Color(0.35, 0.65, 0.85),
	"mire": Color(0.35, 0.55, 0.35),
}

var battle = Battle.new()
var paused := false
var _round := 0
var _timer := 0.0
var _pause_button: Button


func _ready() -> void:
	_restart()
	_pause_button = _button("Pause", Vector2(40, 1140), func() -> void:
		paused = not paused
		_pause_button.text = "Resume" if paused else "Pause")
	_button("Step", Vector2(210, 1140), func() -> void: _step())
	_button("Restart", Vector2(380, 1140), func() -> void: _restart())
	_button("Keep", Vector2(550, 1140), func() -> void: _toggle_keep())
	_button("Farm", Vector2(550, 40), func() -> void:
		get_tree().change_scene_to_file("res://homestead.tscn"))


func _button(text: String, pos: Vector2, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = Vector2(150, 72)
	button.add_theme_font_size_override("font_size", 30)
	button.pressed.connect(on_press)
	add_child(button)
	return button


func _restart() -> void:
	# Every round reseeds: wild rolls and crits vary, so Restart is
	# a new fight, not a replay of the same loss.
	_round += 1
	var seed_value := 20261224 + _round * 7919 + int(Time.get_ticks_msec() % 100000)
	battle = Battle.new()
	battle.set_seed(seed_value)
	battle.nets = 3
	var levels := {Vector2i(3, 2): 1, Vector2i(4, 2): 2, Vector2i(4, 3): 1}
	battle.setup(Creatures.demo_squad(seed_value), 8, 6, levels)
	paused = false
	if _pause_button:
		_pause_button.text = "Pause"
	queue_redraw()


func _toggle_keep() -> void:
	for u in battle.units:
		if bool(u["wild"]) and battle.alive(u):
			u["keep"] = not bool(u["keep"])
			break
	queue_redraw()


func _process(delta: float) -> void:
	if paused or battle.winner() != "":
		return
	_timer += delta
	if _timer >= 0.9:
		_timer = 0.0
		_step()


func _step() -> void:
	var actor := battle.next_actor()
	if actor != "":
		battle.act(actor)
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, 720, 1280), Color(0.08, 0.09, 0.11))
	draw_string(font, Vector2(40, 70), "Forbidden Bloodlines", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color.WHITE)
	draw_string(font, Vector2(40, 120), "Gambits drive. Break poise, throw the Net.", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.75, 0.78, 0.82))
	draw_string(font, Vector2(40, 160), "Nets: %d   Turns: %d" % [battle.nets, battle.turn_count], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.75, 0.78, 0.82))
	for y in range(battle.grid_h):
		for x in range(battle.grid_w):
			var pos := Vector2i(x, y)
			var level := battle.level_at(pos)
			var shade := 0.16 + 0.07 * float(level)
			var rect := Rect2(ORIGIN + Vector2(x, y) * TILE, Vector2(TILE - 3, TILE - 3))
			draw_rect(rect, Color(shade, shade + 0.03, shade + 0.01))
			if level > 0:
				draw_string(font, rect.position + Vector2(6, 24), str(level), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.8, 0.8, 0.7))
	for pos in battle.fire_tiles():
		var rect := Rect2(ORIGIN + Vector2(pos) * TILE, Vector2(TILE - 3, TILE - 3))
		draw_rect(rect, Color(0.85, 0.35, 0.10, 0.45))
	for u in battle.units:
		if u["captured"]:
			continue
		var center := ORIGIN + (Vector2(u["pos"]) + Vector2(0.5, 0.5)) * TILE
		var color: Color = COLORS.get(u["dominant"], Color.WHITE)
		if u["ko"] or u["dead"]:
			color = color.darkened(0.65)
		draw_circle(center, 30.0, color)
		draw_arc(center, 30.0, 0.0, TAU, 40, Color.WHITE if u["team"] == "player" else Color(0.2, 0.2, 0.2), 3.0)
		var label := String(u["name"]).split(" ")[0]
		draw_string(font, center + Vector2(-34, -38), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
		# HP bar, then poise bar under it.
		var hp_frac := clampf(float(u["hp"]) / float(u["max_hp"]), 0.0, 1.0)
		draw_rect(Rect2(center + Vector2(-32, 34), Vector2(64, 7)), Color(0.25, 0.25, 0.25))
		draw_rect(Rect2(center + Vector2(-32, 34), Vector2(64.0 * hp_frac, 7)), Color(0.35, 0.85, 0.40))
		var poise_frac := clampf(float(u["poise"]) / float(u["poise_max"]), 0.0, 1.0)
		draw_rect(Rect2(center + Vector2(-32, 43), Vector2(64, 5)), Color(0.25, 0.25, 0.25))
		draw_rect(Rect2(center + Vector2(-32, 43), Vector2(64.0 * poise_frac, 5)), Color(0.95, 0.80, 0.30))
		var flags := ""
		if bool(u["keep"]):
			flags += "KEEP "
		if int(u["stun_turns"]) > 0:
			flags += "STUNNED "
		if u["ko"]:
			flags += "KO "
		if flags != "":
			draw_string(font, center + Vector2(-34, 66), flags, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 0.85, 0.35))
	var log_y := 720.0
	var lines: Array = battle.log_lines.slice(maxi(0, battle.log_lines.size() - 11))
	for line in lines:
		draw_string(font, Vector2(40, log_y), String(line), HORIZONTAL_ALIGNMENT_LEFT, 640, 23, Color(0.85, 0.87, 0.90))
		log_y += 32.0
	var winner := battle.winner()
	if winner != "":
		var text := "Squad wins." if winner == "player" else "Wild wins. Knockout, not death. Restart."
		draw_string(font, Vector2(40, 1105), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.85, 0.35))
