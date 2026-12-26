extends RefCounted
## The one Settings surface, same from title and from
## battle pause (TODO 1). The toolbox settings_ui owns
## the rows; this factory owns the wiring every host
## shares: the settings resource, live apply on save
## (frame cap, buses, sensitivity/camera/quality/reduce
## motion consumers, UiSound volume), and the extra rows
## (privacy summary, weather air, Title Screen door).
## Hosts differ only in where Close returns and what the
## Title Screen door does, so those arrive as callables.
##
## Two settings files, two jobs, never crossed: the
## toolbox resource (user://settings.json) drives the
## rows; src/settings.gd drives UiSound gain and weather
## air. Binding one where the other belongs was the
## title-open bug this factory closes: open_settings
## always receives the resource returned here.

const SettingsUi = preload("res://addons/save/settings_ui.gd")
const SettingsRes = preload("res://addons/save/settings.gd")
const OwnSettings = preload("res://src/settings.gd")
const SettingsLive = preload("res://src/settings_live.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const ButtonStyle = preload("res://src/button_style.gd")
const Palette = preload("res://src/palette.gd")
const UiKit = preload("res://addons/ui_kit/ui_kit.gd")
const ReleaseGate = preload("res://addons/release_gate/release_gate.gd")


## Build and host the surface. Returns
## {"panel": Control, "res": Resource}; the host opens
## it through its PauseToolkit with that res, and the
## toolkit's origin decides where Close returns.
static func build(host: Node, layer: CanvasLayer, pause,
		on_closed: Callable,
		on_title_door: Callable,
		show_title_door := true) -> Dictionary:
	var panel = SettingsUi.new()
	var res = SettingsRes.new()
	res.load_settings()
	pause.build_settings_ui(layer, panel, res, func() -> void:
		res.apply()
		SettingsLive.refresh()
		CreatureBody.repin_quality()
		var sound = host.get_node_or_null("/root/UiSound")
		if sound != null and sound.settings != null:
			sound.settings.set_volume(res.sfx_volume)
		# Air row and Reduce motion cap apply live: the
		# scene's air rebuilds under the new saved mode
		# on Save/Close, not next scene entry.
		_refresh_air(host),
		on_closed)
	# No key-binding surface exists, so the Controls row
	# does not ship: a dead door is worse than no door.
	var controls = panel.find_child("Controls", true, false)
	if controls != null:
		controls.visible = false
	var kit := UiKit.new(Palette.kit_config())
	var privacy := Label.new()
	privacy.name = "PrivacySummary"
	privacy.text = ReleaseGate.PRIVACY_SUMMARY
	privacy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	privacy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_extra_row(privacy)
	# Mute lived in the own file with no door: Reset
	# lifted it, nothing could set or clear it, so a
	# muted player had no way back short of defaults.
	# Sound row toggles it live, like Air.
	var sound_row := ButtonStyle.apply(
		kit.button("Sound: On", {}))
	sound_row.name = "SoundRow"
	sound_row.custom_minimum_size = Vector2(300, 56)
	sound_row.pressed.connect(func() -> void:
		var own = _own(host)
		own.set_muted(not own.muted)
		sound_row.text = _sound_word(own))
	sound_row.text = _sound_word(_own(host))
	panel.add_extra_row(sound_row)
	var air := ButtonStyle.apply(kit.button("Air: Full", {}))
	air.name = "AirRow"
	air.custom_minimum_size = Vector2(300, 56)
	air.pressed.connect(func() -> void:
		var own = _own(host)
		own.cycle_weather_air()
		air.text = own.weather_word()
		_refresh_air(host))
	air.text = _own(host).weather_word()
	panel.add_extra_row(air)
	# Reset to Defaults resets the toolbox rows and emits
	# applied; the extra rows live in the own file, so
	# without this the Air row and mute survived a reset
	# that claimed defaults. Runs after the toolbox reset
	# (connected first), refreshes label and live air.
	var reset = panel.find_child("Reset", true, false)
	if reset != null:
		reset.pressed.connect(func() -> void:
			var own = _own(host)
			own.reset_extras()
			air.text = own.weather_word()
			sound_row.text = _sound_word(own)
			_refresh_air(host))
	# No Title Screen door on the title itself: the
	# player is already home, so the row would be a
	# dead button that only closes the panel, the same
	# dead-door class as Controls above. Every other
	# host carries it.
	if show_title_door:
		var title_door := ButtonStyle.apply(
			kit.button("Title Screen", {}))
		title_door.name = "TitleDoor"
		title_door.custom_minimum_size = Vector2(300, 56)
		# The door leaves the scene from farm, map, and
		# battle, so it closes first like Back/Close:
		# slider intent saves and applies before the host
		# changes scene, never dropped on the way out.
		title_door.pressed.connect(func() -> void:
			panel.close()
			on_title_door.call())
		panel.add_extra_row(title_door)
	panel.visibility_changed.connect(func() -> void:
		if panel.visible:
			var own = _own(host)
			air.text = own.weather_word()
			sound_row.text = _sound_word(own))
	return {"panel": panel, "res": res}


## Plain toggle word; sound_word's percent duplicates
## the SFX slider and goes stale while it drags.
static func _sound_word(own: Resource) -> String:
	return "Sound: Off" if own.muted else "Sound: On"


## Rebuild every live air node under the host with the
## saved mode. Locked explicit modes refuse inside.
static func _refresh_air(host: Node) -> void:
	for node in host.find_children("WeatherAir", "Node3D",
			true, false):
		if node.has_method("refresh_saved_mode"):
			node.refresh_saved_mode()


## The UiSound/air settings: UiSound's own resource, so
## the Air row edits what every scene reads. Fallback
## only if the autoload is missing (headless probes).
static func _own(host: Node) -> Resource:
	var sound = host.get_node_or_null("/root/UiSound")
	if sound != null and sound.settings != null:
		return sound.settings
	var fresh = OwnSettings.new()
	fresh.load_settings()
	return fresh
