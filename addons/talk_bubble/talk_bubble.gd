class_name TalkBubbleToolkit
extends RefCounted
## Talk bubble: nearby non-fighting characters pop
## proper speech bubbles, runic and unintelligible,
## with noticeable ? and ! and a few emojis for
## surprise, confusion, laughing. No floating words:
## bubbles only, nothing readable inside.
## Caller: build(host) once, show_content(bubble,
## roll_content(rng), now), tick(bubble, now) per
## frame. Times are caller clock seconds.
## Install: one preload line.
const LIFE_SEC := 2.2
const POP_SEC := 0.18
const FADE_SEC := 0.45
const RUNES := "ᚠᚢᚦᚨᚱᚲᚷᚹᚺᚾᛁᛃᛇᛈᛉᛊᛏᛒᛖᛗᛚᛜᛞᛟ"
const EMOJI := {
	"surprise": "😲",
	"confusion": "🤔",
	"laugh": "🤣",
}
## Emoji pools per mood: a few each, combos procedural
## so repeats stay rare. Lots of types, no canned
## sayings, fully random, no context.
const EMOJI_POOLS := {
	"surprise": ["😲", "😮", "🫢", "😳", "🤯"],
	"confusion": ["🤔", "😕", "🫤", "😵‍💫", "🙃"],
	"laugh": ["🤣", "😂", "😆", "🤭", "😹"],
}
## Roll weights shaping: runic talk most of the time,
## symbols and emoji moods noticeable, never spammy.
const WEIGHTS := {
	"runic": 0.52, "question": 0.12, "exclaim": 0.12,
	"surprise": 0.08, "confusion": 0.08, "laugh": 0.08,
}

static func runic_line(rng: RandomNumberGenerator) -> String:
	var words: Array[String] = []
	for w in rng.randi_range(1, 4):
		var word := ""
		for i in rng.randi_range(2, 6):
			word += RUNES[rng.randi_range(0, RUNES.length() - 1)]
		words.append(word)
	return " ".join(words)

static func _symbol_cluster(rng: RandomNumberGenerator,
		base: String) -> String:
	# ?, ??, ?!, !?, !!! and friends, procedural.
	var out := base
	var extra := rng.randi_range(0, 3)
	for i in extra:
		out += "?" if rng.randf() < 0.5 else "!"
	return out

static func _emoji_combo(rng: RandomNumberGenerator,
		kind: String) -> String:
	var pool: Array = EMOJI_POOLS[kind]
	var out: String = pool[rng.randi_range(0, pool.size() - 1)]
	var roll := rng.randf()
	if roll < 0.22:
		out += pool[rng.randi_range(0, pool.size() - 1)]
	elif roll < 0.34:
		out += _symbol_cluster(rng,
			"?" if rng.randf() < 0.5 else "!")
	elif roll < 0.44:
		out = runic_line(rng) + " " + out
	return out

static func roll_content(rng: RandomNumberGenerator) -> Dictionary:
	var roll := rng.randf()
	var acc := 0.0
	var kind := "runic"
	for k in WEIGHTS:
		acc += float(WEIGHTS[k])
		if roll < acc:
			kind = k
			break
	match kind:
		"question":
			return {"kind": kind,
				"text": _symbol_cluster(rng, "?")}
		"exclaim":
			return {"kind": kind,
				"text": _symbol_cluster(rng, "!")}
		"surprise", "confusion", "laugh":
			return {"kind": kind,
				"text": _emoji_combo(rng, kind)}
		_:
			var text := runic_line(rng)
			# Punctuation rides the runes sometimes, so
			# the mood reads even when the words cannot.
			var tail := rng.randf()
			if tail < 0.16:
				text += _symbol_cluster(rng, "?")
			elif tail < 0.32:
				text += _symbol_cluster(rng, "!")
			elif tail < 0.40:
				var moods := ["surprise", "confusion", "laugh"]
				var mood: String = moods[
					rng.randi_range(0, moods.size() - 1)]
				text += " " + _emoji_combo(rng, mood)
			return {"kind": "runic", "text": text}

## Bubble shape texture drawn in code: cream rounded
## bubble, dark rim, tail pointing down at the head.
## One cached texture for every bubble.
static var _shape_tex: ImageTexture
static func shape_texture() -> ImageTexture:
	if _shape_tex != null:
		return _shape_tex
	var w := 256
	var h := 176
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cream := Color(0.99, 0.97, 0.90, 0.96)
	var rim := Color(0.16, 0.12, 0.22, 0.98)
	# Rounded rect body: x 8..248, y 8..124, radius 34.
	# Tail: triangle from (104,120) (150,120) to (118,168).
	for y in h:
		for x in w:
			var in_body := false
			var in_rim := false
			for inset in [0.0, 5.0]:
				var x0: float = 8.0 + float(inset)
				var x1: float = 248.0 - float(inset)
				var y0: float = 8.0 + float(inset)
				var y1: float = 124.0 - float(inset)
				var r: float = 34.0 - float(inset)
				var cx := clampf(float(x), x0 + r, x1 - r)
				var cy := clampf(float(y), y0 + r, y1 - r)
				var inside: bool = Vector2(x, y).distance_to(
					Vector2(cx, cy)) <= r \
					and x >= x0 and x <= x1 \
					and y >= y0 and y <= y1
				if inset == 0.0:
					in_rim = inside
				else:
					in_body = inside
			# Tail barycentric test, rim then cream inset.
			var tail := _in_triangle(Vector2(x, y),
				Vector2(100, 116), Vector2(154, 116),
				Vector2(116, 170))
			var tail_in := _in_triangle(Vector2(x, y),
				Vector2(108, 116), Vector2(146, 116),
				Vector2(118, 160))
			if in_body or tail_in:
				img.set_pixel(x, y, cream)
			elif in_rim or tail:
				img.set_pixel(x, y, rim)
	_shape_tex = ImageTexture.create_from_image(img)
	return _shape_tex

static func _in_triangle(p: Vector2, a: Vector2,
		b: Vector2, c: Vector2) -> bool:
	var d := (b.y - c.y) * (a.x - c.x) \
		+ (c.x - b.x) * (a.y - c.y)
	if absf(d) < 0.001:
		return false
	var u := ((b.y - c.y) * (p.x - c.x)
		+ (c.x - b.x) * (p.y - c.y)) / d
	var v := ((c.y - a.y) * (p.x - c.x)
		+ (a.x - c.x) * (p.y - c.y)) / d
	return u >= 0.0 and v >= 0.0 and u + v <= 1.0

## Build one bubble under host (the character body).
## Hidden until show_content. Billboard shape and
## text ride together above the head.
static func build(host: Node3D,
		height: float = 2.55) -> Node3D:
	var bubble := Node3D.new()
	bubble.name = "TalkBubble"
	bubble.position = Vector3(0, height, 0)
	bubble.visible = false
	host.add_child(bubble)
	var shape := Sprite3D.new()
	shape.name = "BubbleShape"
	shape.texture = shape_texture()
	shape.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shape.pixel_size = 0.0042
	shape.no_depth_test = false
	shape.render_priority = 1
	bubble.add_child(shape)
	var label := Label3D.new()
	label.name = "BubbleText"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 72
	label.modulate = Color(0.14, 0.10, 0.20)
	label.outline_size = 10
	label.outline_modulate = Color(0.14, 0.10, 0.20)
	label.position = Vector3(0, 0.10, 0)
	label.render_priority = 2
	bubble.add_child(label)
	bubble.set_meta("talk_shown_at", -999.0)
	return bubble

## Pure: pop scale at a bubble age. Reduce motion (or a
## junk clock) rests at full size from the first frame;
## the fade still reads, like the lab hearts. Row off is
## the authored overshoot pop, the positive control.
static func pop_scale(age: float, reduce: bool) -> float:
	if reduce or not is_finite(age) or age >= POP_SEC:
		return 1.0
	var t := clampf(age, 0.0, POP_SEC) / POP_SEC
	# Overshoot pop: 0.2 -> 1.12 -> 1.0.
	return 0.2 + 0.92 * sin(t * PI * 0.5) \
		+ 0.12 * sin(t * PI)


static func show_content(bubble: Node3D,
		content: Dictionary, now: float,
		reduce: bool = false) -> void:
	if bubble == null:
		return
	var label := bubble.get_node_or_null("BubbleText") as Label3D
	if label:
		label.text = str(content.get("text", ""))
		# Emoji keep their own colors; runes/symbols dark.
		var has_emoji := false
		for pool in EMOJI_POOLS.values():
			for e in pool:
				if label.text.find(e) >= 0:
					has_emoji = true
		label.modulate = Color(1, 1, 1) if has_emoji \
			else Color(0.14, 0.10, 0.20)
		# Long runic lines shrink to stay in the bubble.
		label.font_size = 72 if label.text.length() <= 4 \
			else 48 if label.text.length() <= 8 \
			else 36 if label.text.length() <= 13 else 30
	var shape := bubble.get_node_or_null("BubbleShape") as Sprite3D
	if shape:
		shape.modulate = Color(1, 1, 1, 1)
		# Bubble widens for long runic lines.
		var text_len := str(content.get("text", "")).length()
		shape.scale.x = 1.0 if text_len <= 8 \
			else 1.35 if text_len <= 13 else 1.6
	bubble.set_meta("talk_shown_at", now)
	# First frame already honors the row: no 0.2 flash
	# for a player who asked for stillness.
	bubble.scale = Vector3.ONE * pop_scale(0.0, reduce)
	bubble.visible = true

## Pop in with a little overshoot, hold, fade out.
## Reduce motion rests at full size; fade still reads.
static func tick(bubble: Node3D, now: float,
		reduce: bool = false) -> void:
	if bubble == null or not bubble.visible:
		return
	var age := now - float(bubble.get_meta("talk_shown_at", now))
	if age >= LIFE_SEC:
		bubble.visible = false
		return
	bubble.scale = Vector3.ONE * pop_scale(age, reduce)
	var alpha := 1.0
	if age > LIFE_SEC - FADE_SEC:
		alpha = clampf((LIFE_SEC - age) / FADE_SEC, 0.0, 1.0)
	var label := bubble.get_node_or_null("BubbleText") as Label3D
	if label:
		label.modulate.a = alpha
	var shape := bubble.get_node_or_null("BubbleShape") as Sprite3D
	if shape:
		shape.modulate.a = alpha
