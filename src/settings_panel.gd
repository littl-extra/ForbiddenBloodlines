extends PanelContainer
## The sound panel, one surface for every scene that
## offers it (title door, battle pause). PauseToolkit
## hosts it: bind(settings) before open, closed when the
## player backs out, and the host returns to wherever
## the panel was opened from.
##
## The panel owns no rules. It writes through the
## settings resource, which persists at once, and
## UiSound reads the same resource on every tone, so a
## change is heard in the scene you are standing in,
## not after a restart. Dragging the slider previews on
## release, not on every tick: a thumb scrubbing volume
## should not machine-gun tones.

signal closed

const Settings = preload("res://src/settings.gd")
const ButtonStyle = preload("res://src/button_style.gd")
const Palette = preload("res://src/palette.gd")
const UiKit = preload("res://addons/ui_kit/ui_kit.gd")

var _settings: Resource
var _slider: HSlider
var _mute_button: Button
var _air_button: Button
var _word: Label


func _init() -> void:
	name = "SettingsPanel"
	# Centered at any frame size; 560 wide leaves thumb
	# room inside the 720 reference width.
	anchor_left = 0.5
	anchor_top = 0.5
	anchor_right = 0.5
	anchor_bottom = 0.5
	offset_left = -280
	offset_top = -300
	offset_right = 280
	offset_bottom = 300
	visible = false
	var kit := UiKit.new(Palette.kit_config())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 26)
	add_child(box)
	var title := kit.label("Sound", {"size": "title"})
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	box.add_child(title)
	_word = kit.label("", {})
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.add_theme_font_size_override("font_size", 30)
	box.add_child(_word)
	var row := kit.slider({
		"label": "Volume", "min": 0.0, "max": 100.0,
		"step": 1.0, "value": 100.0, "decimals": 0,
		"unit": "%",
		"on_changed": func(v: float) -> void:
			if _settings != null:
				_settings.set_volume(v / 100.0)
				_refresh_word(),
	})
	row.custom_minimum_size = Vector2(480, 72)
	# The row labels wrap one letter wide without a floor:
	# the slider expands and starves them (seen on render).
	(row.get_child(0) as Label).custom_minimum_size.x = 118
	(row.get_child(0) as Label).add_theme_font_size_override(
		"font_size", 28)
	(row.get_meta("value_label") as Label) \
		.custom_minimum_size.x = 84
	(row.get_meta("value_label") as Label) \
		.add_theme_font_size_override("font_size", 28)
	box.add_child(row)
	_slider = row.get_meta("slider")
	_slider.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			_preview())
	_mute_button = ButtonStyle.apply(kit.button("Mute", {}))
	_mute_button.custom_minimum_size = Vector2(480, 76)
	_mute_button.add_theme_font_size_override("font_size", 32)
	_mute_button.pressed.connect(func() -> void:
		if _settings == null:
			return
		_settings.set_muted(not _settings.muted)
		_refresh_word()
		# The click for this press already ran while the
		# old state held, so unmuting previews by hand.
		if not _settings.muted:
			_preview())
	box.add_child(_mute_button)
	_air_button = ButtonStyle.apply(kit.button("Air: Full", {}))
	_air_button.custom_minimum_size = Vector2(480, 76)
	_air_button.add_theme_font_size_override("font_size", 32)
	_air_button.pressed.connect(func() -> void:
		if _settings == null:
			return
		_settings.cycle_weather_air()
		_refresh_word())
	box.add_child(_air_button)
	var note := kit.label(
		"One knob for clicks, creatures, battle and farm. "
		+ "Air is weather you can see, never rules. " + "It stays set when a new empire starts.", {})
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 25)
	box.add_child(note)
	var title_door := ButtonStyle.apply(kit.button("Title Screen", {}))
	title_door.custom_minimum_size = Vector2(480, 76)
	title_door.add_theme_font_size_override("font_size", 32)
	title_door.pressed.connect(func() -> void:
		var gs = get_node_or_null("/root/GameState")
		if gs != null and gs.empire_live:
			gs.return_to_title(get_tree())
		else:
			get_tree().change_scene_to_file("res://title.tscn"))
	box.add_child(title_door)
	var close := ButtonStyle.apply(kit.button("Close", {"variant": "primary"}))
	close.custom_minimum_size = Vector2(480, 76)
	close.add_theme_font_size_override("font_size", 32)
	close.pressed.connect(func() -> void:
		visible = false
		closed.emit())
	box.add_child(close)


## PauseToolkit seam: the resource the panel edits.
func bind(res: Resource) -> void:
	_settings = res
	_refresh()


## PauseToolkit seam: show saved truth, never stale.
func open() -> void:
	if _settings == null:
		_settings = Settings.new()
		_settings.load_settings()
	_refresh()
	visible = true


func _refresh() -> void:
	if _settings == null:
		return
	_slider.set_value_no_signal(_settings.volume * 100.0)
	# The kit row's value label only follows real drags;
	# a reopened panel must not show last visit's number.
	var row := _slider.get_parent()
	if row != null and row.has_meta("value_label"):
		(row.get_meta("value_label") as Label).text = \
			"%d%%" % int(round(_settings.volume * 100.0))
	_refresh_word()


func _refresh_word() -> void:
	if _settings == null:
		return
	_word.text = _settings.sound_word()
	_mute_button.text = "Unmute" if _settings.muted else "Mute"
	_air_button.text = _settings.weather_word()


func _preview() -> void:
	var sound = get_node_or_null("/root/UiSound")
	if sound != null:
		sound.play_tone(660.0, 0.14, 220.0, "sine", -10.0)
