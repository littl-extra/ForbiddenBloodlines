extends Node
## UI sound for the whole game, in one place.
##
## Every Button anywhere gets a soft click the moment it
## enters the tree, so no scene wires its own and no new
## button can ship silent. Disabled buttons never emit
## pressed, so a greyed order stays quiet on its own.
## Backing-out words (Cancel, Back, Close, Retreat) click
## lower than moving-forward words: the ear learns the
## direction before the eye reads the result.
##
## The expedition map also breathes: sparse bird chirps on
## a deterministic schedule, quiet enough to sit under
## play. Battle, lab, and farm keep their own voices and
## get no ambience from here.

var _pool: Array = []
var _next := 0
var _cache: Dictionary = {}
var _clicks := 0
var _ambience_clock := 0.0
var _ambience_step := 0


## Pure: which click a button label earns.
static func click_kind(text: String) -> String:
	var words := text.to_lower()
	for back_word in ["cancel", "back", "close", "retreat"]:
		if words.contains(back_word):
			return "back"
	return "tap"


## Pure: one tone table owns both clicks.
static func click_tone(kind: String) -> Dictionary:
	if kind == "back":
		return {"freq": 340.0, "dur": 0.07, "slide": -90.0}
	return {"freq": 620.0, "dur": 0.06, "slide": 140.0}


## Pure: the map's chirp schedule. Most steps are silence;
## a chirp is two short notes a third apart, pitch walking
## a pentatonic ladder so repeats never sound stamped.
## Deterministic: same step, same note, testable headless.
static func ambience_note(step: int) -> Dictionary:
	if step < 0 or step % 3 != 2:
		return {}
	var ladder := [1568.0, 1760.0, 2093.0, 2349.0, 2637.0]
	var base: float = ladder[(step / 3) % ladder.size()]
	return {"freq": base, "dur": 0.09, "slide": 320.0,
		"answer": base * 1.26}


func _ready() -> void:
	for i in range(4):
		var player := AudioStreamPlayer.new()
		player.volume_db = -16.0
		add_child(player)
		_pool.append(player)
	get_tree().node_added.connect(_hook)
	_hook_tree(get_tree().root)


func _hook_tree(node: Node) -> void:
	_hook(node)
	for child in node.get_children():
		_hook_tree(child)


func _hook(node: Node) -> void:
	if node is Button and int(node.get_meta(
			"ui_sound_hooked", 0)) != get_instance_id():
		node.set_meta("ui_sound_hooked", get_instance_id())
		(node as Button).pressed.connect(
			_on_button_pressed.bind(node))


func _on_button_pressed(button: Button) -> void:
	_clicks += 1
	var tone := click_tone(click_kind(button.text))
	_tone(float(tone["freq"]), float(tone["dur"]),
		float(tone["slide"]))


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path != "res://expedition.tscn":
		_ambience_clock = 0.0
		return
	_ambience_clock += delta
	if _ambience_clock < 4.5:
		return
	_ambience_clock = 0.0
	_ambience_step += 1
	var note := ambience_note(_ambience_step)
	if note.is_empty():
		return
	_tone(float(note["freq"]), float(note["dur"]),
		float(note["slide"]), -24.0)
	var answer := create_tween()
	answer.tween_interval(0.14)
	answer.tween_callback(_tone.bind(float(note["answer"]),
		0.08, -200.0, -26.0))


func _tone(freq: float, dur: float, slide: float,
		volume_db := -16.0) -> void:
	var key := "%d_%d_%d" % [int(freq), int(dur * 100), int(slide)]
	if not _cache.has(key):
		var rate := 22050
		var frames := int(rate * dur)
		var data := PackedByteArray()
		data.resize(frames * 2)
		for i in range(frames):
			var t := float(i) / rate
			var env := sin(PI * float(i) / frames)
			var sample := int(sin(TAU * (freq + slide * t) * t)
				* 7000.0 * env)
			data.encode_s16(i * 2, sample)
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = rate
		stream.data = data
		_cache[key] = stream
	if _pool.is_empty():
		return
	var player: AudioStreamPlayer = _pool[_next % _pool.size()]
	_next += 1
	player.volume_db = volume_db
	player.stream = _cache[key]
	player.play()
