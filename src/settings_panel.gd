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
const Haptics = preload("res://addons/haptics/haptics.gd")
const FatScrollbar = preload(
	"res://addons/fat_scrollbar/fat_scrollbar.gd")
const FatSlider = preload(
	"res://addons/fat_slider/fat_slider.gd")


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
	# Adopt at build, not only on apply: every scene
	# builds a fresh resource from the file, but the
	# live cache kept pointing at the last scene's
	# panel resource, so preview or failed-save values
	# the file never took kept paying consumers while
	# this panel showed saved truth. One resource from
	# scene entry, panel and consumers together.
	SettingsLive.adopt(res)
	pause.build_settings_ui(layer, panel, res, func() -> void:
		_apply_live(host, res),
		on_closed)
	# Rows preview live while the panel is open: Sound and
	# Air already did, but the sliders and options only
	# applied on Save/Close, so a player dragging volume
	# heard nothing change and could not judge the value
	# they were setting. Close still saves, as before.
	var preview := func(_v = null) -> void:
		if panel.visible:
			_preview(host, panel, res)
	panel._sfx.value_changed.connect(preview)
	panel._music.value_changed.connect(preview)
	panel._sens.value_changed.connect(preview)
	panel._dist.value_changed.connect(preview)
	panel._quality.item_selected.connect(preview)
	panel._frames.item_selected.connect(preview)
	panel._motion.toggled.connect(preview)
	# Gain preview alone is still blind: nothing sounds
	# while a volume slider drags (ambience is sparse,
	# the battle pulse sits behind pause), so the player
	# cannot judge the value they just set. Releasing a
	# volume drag plays one short tone at the new gain,
	# each row paying its own slider.
	panel._sfx.drag_ended.connect(func(changed: bool) -> void:
		if changed and panel.visible:
			_play_preview_tone(host, false))
	panel._music.drag_ended.connect(func(changed: bool) -> void:
		if changed and panel.visible:
			_play_preview_tone(host, true))
	# Dropdown choices answer like every other commit:
	# opening Quality or Frame cap clicks (the pressed
	# hook), but choosing from the menu committed silent,
	# and neither row changes anything visible in the
	# panel, so the choice landed with no reply at all.
	# Selection tones in the click voice, paying SFX;
	# Sound Off still mutes it. Programmatic restates
	# (open, Reset) set selected without the signal, so
	# only a player's choice speaks.
	for option in [panel._quality, panel._frames]:
		option.item_selected.connect(func(_i: int) -> void:
			if panel.visible:
				_play_preview_tone(host, false))
	# Sensitivity and Camera distance releases answer
	# like the volume releases and dropdown choices:
	# both drags committed silent, and sensitivity
	# changes nothing visible in the panel at all, so
	# the value landed with no reply. Release tones in
	# the click voice, paying SFX; an unchanged release
	# stays silent and Sound Off still mutes it.
	for slider in [panel._sens, panel._dist]:
		slider.drag_ended.connect(func(changed: bool) -> void:
			if changed and panel.visible:
				_play_preview_tone(host, false))
	# Key steps answer like releases: a focused slider
	# steps on arrow keys (and pad buttons) with no
	# drag, so no drag_ended ever fired and the value
	# landed silent, volume unjudgeable at the gain
	# just set. A wheel notch over the slider steps it
	# the same silent way. gui_input runs before the
	# slider moves, so capture the value and answer
	# deferred, once the preview has applied the new
	# row; a step that cannot move the row stays
	# silent. Mouse and touch drags keep the release
	# blip, never a second tone.
	for entry in [[panel._sfx, false],
			[panel._music, true],
			[panel._sens, false],
			[panel._dist, false]]:
		var key_slider := entry[0] as HSlider
		var key_music := bool(entry[1])
		key_slider.gui_input.connect(
			func(event: InputEvent) -> void:
				if event is InputEventKey \
						or event is InputEventJoypadButton \
						or event is InputEventAction \
						or (event is InputEventMouseButton \
							and event.pressed \
							and event.button_index in [
								MOUSE_BUTTON_WHEEL_UP,
								MOUSE_BUTTON_WHEEL_DOWN,
								MOUSE_BUTTON_WHEEL_LEFT,
								MOUSE_BUTTON_WHEEL_RIGHT]):
					var before := key_slider.value
					(func() -> void:
						if panel.visible \
								and key_slider.value != before:
							_play_preview_tone(
								host, key_music)
					).call_deferred())
	# No key-binding surface exists, so the Controls row
	# does not ship: a dead door is worse than no door.
	var controls = panel.find_child("Controls", true, false)
	if controls != null:
		controls.visible = false
	var kit := UiKit.new(Palette.kit_config())
	# Mute lived in the own file with no door: Reset
	# lifted it, nothing could set or clear it, so a
	# muted player had no way back short of defaults.
	# Sound row toggles it live, like Air. Connection
	# order is load-bearing: this handler connects
	# before the row enters the tree, so it unmutes
	# before UiSound's click hook (connected on
	# node_added) fires, and turning Sound back On
	# answers with its click. Reorder that and the On
	# press goes silent, the Reset-click class; the
	# pin in test_empire holds both directions.
	var sound_row := ButtonStyle.apply(
		kit.button("Sound: On", {}))
	sound_row.name = "SoundRow"
	sound_row.custom_minimum_size = Vector2(300, 56)
	sound_row.pressed.connect(func() -> void:
		var own = _own(host)
		var landed: bool = own.set_muted(not own.muted)
		sound_row.text = _sound_word(own)
		_note_extra_press(panel, landed))
	sound_row.text = _sound_word(_own(host))
	# Battle big beats and confirmed marches buzz the
	# phone, but no row could stop it: Sound Off muted
	# every tone and the buzz kept coming. Vibration is
	# its own door, live like Sound and Air.
	var vibration_row := ButtonStyle.apply(
		kit.button("Vibration: On", {}))
	vibration_row.name = "VibrationRow"
	vibration_row.custom_minimum_size = Vector2(300, 56)
	vibration_row.pressed.connect(func() -> void:
		var own = _own(host)
		var landed: bool = own.set_vibration(
			not own.vibration)
		Haptics.enabled = bool(own.vibration)
		vibration_row.text = _vibration_word(own)
		_note_extra_press(panel, landed)
		# Turning it on answers in the hand, like a
		# volume release blip answers in the ear: the
		# label alone cannot tell the player the buzz
		# they just allowed actually works. Off stays
		# silent; that silence is the setting.
		var ms := vibration_preview_ms(bool(own.vibration))
		if ms > 0:
			var buzz = Haptics.new()
			buzz.pulse(ms)
			buzz.free())
	vibration_row.text = _vibration_word(_own(host))
	# Sound and Vibration are sibling toggles and share
	# one row: a full extra row pushed Close below the
	# landscape fold, and shrinking every row to fit it
	# would make all of them small to save one.
	var toggle_row := HBoxContainer.new()
	sound_row.size_flags_horizontal = \
		Control.SIZE_EXPAND_FILL
	vibration_row.size_flags_horizontal = \
		Control.SIZE_EXPAND_FILL
	toggle_row.add_child(sound_row)
	toggle_row.add_child(vibration_row)
	panel.add_extra_row(toggle_row)
	var air := ButtonStyle.apply(kit.button("Air: Full", {}))
	air.name = "AirRow"
	air.custom_minimum_size = Vector2(300, 56)
	air.pressed.connect(func() -> void:
		var own = _own(host)
		var landed: bool = own.cycle_weather_air()
		air.text = _air_word(host, res)
		_refresh_air(host)
		_note_extra_press(panel, landed))
	air.text = _air_word(host, res)
	panel.add_extra_row(air)
	# Save and every exit retry the extra rows' own
	# file too: their presses persist at once, but a
	# failed press used to leave over a toolbox save
	# that never touched that file, reverting silently
	# next launch. One retry seam, both files answered.
	panel.set_extra_save(func() -> bool:
		return _own(host).save_settings())
	# Reduce motion caps Full air at Reduced live, so
	# toggling it restates the Air row at once; connected
	# after the preview above, which adopts the toggle
	# into the resource this label reads.
	panel._motion.toggled.connect(func(_on: bool) -> void:
		if panel.visible:
			air.text = _air_word(host, res))
	# Reset to Defaults resets the toolbox rows and emits
	# applied; the extra rows live in the own file, so
	# without this the Air row and mute survived a reset
	# that claimed defaults. Runs after the toolbox reset
	# (connected first), refreshes label and live air.
	var reset = panel.find_child("Reset", true, false)
	if reset != null:
		# Pre-reset Music volume, captured on button_down:
		# the toolbox reset handler runs before this one
		# and has already restored the row by the time it
		# fires, so the silenced value is gone from res.
		var pre_reset_music := [-1.0]
		reset.button_down.connect(func() -> void:
			pre_reset_music[0] = float(res.music_volume))
		reset.pressed.connect(func() -> void:
			var own = _own(host)
			var was_muted: bool = bool(own.muted)
			var was_vibration: bool = bool(own.vibration)
			var landed: bool = own.reset_extras()
			Haptics.enabled = bool(own.vibration)
			air.text = _air_word(host, res)
			sound_row.text = _sound_word(own)
			vibration_row.text = _vibration_word(own)
			_refresh_air(host)
			# Reset answers like the rows it resets: a
			# volume release blips and Vibration On
			# buzzes, but Reset lifting mute said
			# nothing, its click fired while still
			# muted (this handler unmutes after it),
			# and restoring vibration buzzed nothing.
			# Only a state Reset actually brought back
			# answers; already-default Reset is just
			# its click.
			if was_muted and not own.muted:
				_play_preview_tone(host, false)
			# Music restored from silence answers in its
			# own voice like a Music release blip: SFX at
			# zero is already answered by the click (the
			# toolbox reset restores that gain before the
			# click hook fires), but Music came back under
			# that SFX click without ever speaking.
			if pre_reset_music[0] == 0.0 \
					and float(res.music_volume) > 0.0:
				_play_preview_tone(host, true)
			pre_reset_music[0] = -1.0
			if not was_vibration and own.vibration:
				var buzz = Haptics.new()
				buzz.pulse(vibration_preview_ms(true))
				buzz.free()
			# Toolbox reset already rearmed the face;
			# a failed extras write says so over it.
			if not landed:
				panel.note_save_failed())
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
			# A failed save keeps the panel (and the
			# player) here reading Save failed; the
			# door only leaves once close() leaves.
			if panel.close():
				on_title_door.call())
		panel.add_extra_row(title_door)
	# Privacy is the panel footnote, not a row: added
	# first, it sat between Reduce motion and the
	# Sound/Vibration toggles, three lines of small
	# print splitting the controls the player operates.
	# Added last, it rests below the last control row
	# and above Save, where a footnote belongs.
	var privacy := Label.new()
	privacy.name = "PrivacySummary"
	privacy.text = ReleaseGate.PRIVACY_SUMMARY
	privacy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	privacy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_extra_row(privacy)
	# One button scheme on the whole surface: the extra
	# rows wore indigo stone and gold while the toolbox
	# rows (Back, Quality, Frame cap, Reduce motion,
	# Save, Reset, Close) stayed plain default, two
	# button languages on one panel. Style every button
	# the factory did not already style; press settle
	# rides along and Reduce motion stills it.
	# BaseButton, not Button: Quality, Frame cap, and
	# Reduce motion are option/check siblings and the
	# Button loop walked past them, plain and still.
	for node in panel.find_children("*", "BaseButton",
			true, false):
		var button := node as BaseButton
		if button != null and not button.has_meta(
				"ui_motion_press"):
			ButtonStyle.apply_base(button)
	# The scrollbar was the last plain piece: landscape
	# overflow showed a full-height pale blue bar beside
	# the indigo and gold panel, a third language on the
	# surface. Same fat thumb, palette colors: deep track,
	# gold grabber, brighter under the finger.
	for node in panel.find_children("*", "ScrollContainer",
			true, false):
		var bar := FatScrollbar.apply(
			node as ScrollContainer,
			FatScrollbar.WIDTH, {
				"track": Color(Palette.DEEP_INDIGO, 0.9),
				"grabber": Color(Palette.GOLD, 0.95),
				"grabber_highlight": Palette.BRIGHT_GOLD,
				"grabber_pressed": Palette.SUN_GOLD,
			})
		# The bar's focus ring was the last plain piece
		# on it: track and grabber wore indigo and gold
		# and every slider paid a gold ring, but dragging
		# the bar on a short screen left the engine's
		# grey outline standing after release. Same ring
		# as the sliders, center clear so the grabber
		# reads through it.
		if bar != null:
			bar.add_theme_stylebox_override(
				"focus", _focus_ring())
	# The sliders were the last off-scheme piece: the
	# toolbox default fills sage green with a brown-rimmed
	# grabber, the only green on an indigo and gold panel.
	# Same fat thumb and track, palette colors: gold fill,
	# brighter under the finger, cream grabber rimmed in
	# gold. The remainder track is raised indigo, not the
	# panel's own deep: paid deep, the slider vanished
	# past the knob into the ground and its range did not
	# read (Camera distance at 9 of 30 looked finished).
	for node in panel.find_children("*", "HSlider",
			true, false):
		FatSlider.apply(node as HSlider, FatSlider.HEIGHT, {
			"track": Color(Palette.INDIGO_RAISED, 0.95),
			"area": Color(Palette.GOLD, 0.95),
			"area_hot": Palette.BRIGHT_GOLD,
			"fill": Palette.CREAM,
			"rim": Palette.GOLD,
			"hot_fill": Palette.SUN_GOLD,
			"hot_rim": Palette.BRIGHT_GOLD,
		})
		# The focus ring was the last plain piece: a
		# slider grabs focus on the touch that drags it,
		# and the engine's grey outline stayed around it
		# after release while every button paid a styled
		# focus face. Gold border, center clear so the
		# track and fill read through it.
		(node as HSlider).add_theme_stylebox_override(
			"focus", _focus_ring())
	# The dropdowns were the last plain piece: Quality
	# and Frame cap wore the scheme closed, but tapping
	# one opened a default grey menu over the indigo and
	# gold panel. Same panel language open as closed:
	# deep indigo, gold border, cream words, raised row
	# under the finger.
	for node in panel.find_children("*", "OptionButton",
			true, false):
		var popup := (node as OptionButton).get_popup()
		popup.add_theme_stylebox_override("panel",
			Palette.panel_style(0.98))
		var hover := StyleBoxFlat.new()
		hover.bg_color = Color(Palette.INDIGO_RAISED, 0.98)
		hover.border_color = Palette.GOLD
		hover.set_border_width_all(2)
		hover.set_corner_radius_all(8)
		hover.set_content_margin_all(8)
		popup.add_theme_stylebox_override("hover", hover)
		popup.add_theme_color_override("font_color",
			Palette.CREAM)
		popup.add_theme_color_override("font_hover_color",
			Color(1.0, 0.98, 0.92))
		popup.add_theme_color_override(
			"font_disabled_color",
			Palette.MUTED_CREAM.darkened(0.25))
		# Row words, not menu words: the default menu
		# font read small beside the 22-point rows.
		popup.add_theme_font_size_override("font_size", 21)
		# The choice marks were the last plain piece in
		# the open menu: unselected a near-black engine
		# dot lost on the indigo ground, selected a
		# grey-white ring, so the current choice read
		# by the hover bar alone. Gold ring both ways,
		# cream center only on the chosen row, same
		# drawn-face treatment as the switch.
		popup.add_theme_icon_override("radio_checked",
			_radio_icon(true))
		popup.add_theme_icon_override("radio_unchecked",
			_radio_icon(false))
		popup.add_theme_icon_override("checked",
			_radio_icon(true))
		popup.add_theme_icon_override("unchecked",
			_radio_icon(false))
		# The chevron was the last plain piece on the
		# closed row: a small engine-grey arrow beside
		# cream words on indigo. Fat gold chevron, same
		# drawn-face treatment as the switch.
		(node as OptionButton).add_theme_icon_override(
			"arrow", _arrow_icon())
	# The switch was the last plain piece: Reduce motion
	# wore the scheme as a row, but its toggle stayed the
	# engine's small grey pill, the one control on the
	# panel that did not say its state in the panel's
	# language. Fat track like the sliders: deep indigo
	# off with a cream knob, gold on with the knob home
	# right, gold rim both ways.
	for node in panel.find_children("*", "CheckButton",
			true, false):
		var check := node as CheckButton
		# Icon plus the button scheme's 10px vertical
		# margins outgrew the landscape fit and pushed
		# Close below the fold; the switch row keeps
		# slim vertical margins, icon height decides.
		for state in ["normal", "hover", "pressed",
				"focus", "disabled"]:
			var box := check.get_theme_stylebox(state) \
				as StyleBoxFlat
			if box != null:
				var slim := box.duplicate() as StyleBoxFlat
				slim.content_margin_top = 2.0
				slim.content_margin_bottom = 2.0
				check.add_theme_stylebox_override(
					state, slim)
		check.add_theme_icon_override("checked",
			_switch_icon(true, false))
		check.add_theme_icon_override("unchecked",
			_switch_icon(false, false))
		check.add_theme_icon_override("checked_disabled",
			_switch_icon(true, true))
		check.add_theme_icon_override("unchecked_disabled",
			_switch_icon(false, true))
	# The ground and the words were the last plain
	# pieces: every control wore indigo and gold, but
	# they sat on the pause toolkit's generic near-black
	# panel and every row label, readout, and the title
	# spoke engine white beside the buttons' cream.
	# Panel pays the one panel language; labels pay
	# cream, the title bright gold, privacy muted so it
	# reads as the footnote it is.
	for node in panel.find_children("*", "PanelContainer",
			true, false):
		(node as PanelContainer).add_theme_stylebox_override(
			"panel", Palette.panel_style(0.96))
	for node in panel.find_children("*", "Label",
			true, false):
		var label := node as Label
		var ink := Palette.CREAM
		if label.name == "Title":
			ink = Palette.BRIGHT_GOLD
		elif label.name == "PrivacySummary":
			ink = Palette.MUTED_CREAM
		label.add_theme_color_override("font_color", ink)
		label.add_theme_color_override(
			"font_shadow_color", Palette.TEXT_SHADOW)
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
	# The backdrop was the last plain piece: title dims
	# behind the panel, but farm, map, battle, roster,
	# and lab floated it over the bright live scene, so
	# the modal read as a card pasted on gameplay and
	# the words outside competed with the rows. Same dim
	# language as title, behind the panel, eating outside
	# taps without closing: Back and Close own leaving.
	# Title skips it; its own dim already pays, and two
	# dims would bury the title art twice.
	if show_title_door:
		var dim := ColorRect.new()
		dim.name = "SettingsDim"
		dim.color = Color(0.02, 0.02, 0.08, 0.62)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.add_child(dim)
		panel.move_child(dim, 0)
	panel.visibility_changed.connect(func() -> void:
		if panel.visible:
			# Open reloads the rows from the file
			# (open_settings), so apply that truth:
			# side-effect consumers kept paying
			# preview or failed-save values while
			# the panel showed saved rows.
			_apply_live(host, res)
			var own = _own(host)
			air.text = _air_word(host, res)
			sound_row.text = _sound_word(own)
			vibration_row.text = _vibration_word(own))
	# Build applies, not just adopts: adopting moved
	# the cache pointer to saved truth, but Engine
	# frame cap, the UiSound volume cache, and the
	# quality tier are side effects, and they kept
	# paying the last scene's preview or failed-save
	# values until a row change or Close.
	_apply_live(host, res)
	return {"panel": panel, "res": res}


## One focus ring for the panel's Range controls
## (sliders, scrollbar): gold border, center clear so
## the track and grabber read through it. The engine
## default is a grey outline, the one plain ring on
## an indigo and gold surface.
static func _focus_ring() -> StyleBoxFlat:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Palette.GOLD
	ring.set_border_width_all(3)
	ring.set_corner_radius_all(12)
	return ring


static var _arrow_tex: ImageTexture


## One dropdown chevron, drawn once: fat gold V on
## clear ground, readable at row size where the
## engine's thin grey arrow disappeared.
static func _arrow_icon() -> ImageTexture:
	if _arrow_tex != null:
		return _arrow_tex
	var w := 30
	var h := 20
	var img := Image.create(w, h, false,
		Image.FORMAT_RGBA8)
	var left_a := Vector2(4, 5)
	var bottom := Vector2(15, 15)
	var right_a := Vector2(26, 5)
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := minf(
				_segment_distance(p, left_a, bottom),
				_segment_distance(p, bottom, right_a))
			if d <= 3.5:
				img.set_pixel(x, y, Palette.GOLD)
	_arrow_tex = ImageTexture.create_from_image(img)
	return _arrow_tex


static func _segment_distance(p: Vector2, a: Vector2,
		b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(),
		0.0, 1.0)
	return p.distance_to(a + ab * t)


static var _radio_icons := {}


## One dropdown choice mark, drawn once per state: gold
## ring, cream center only when chosen, center clear
## when not, so the current row reads without the
## hover bar. Unchosen ring dims, never disappears.
static func _radio_icon(chosen: bool) -> ImageTexture:
	if _radio_icons.has(chosen):
		return _radio_icons[chosen]
	var size := 28
	var img := Image.create(size, size, false,
		Image.FORMAT_RGBA8)
	var center := Vector2(size * 0.5, size * 0.5)
	var ring := Palette.GOLD if chosen \
		else Palette.GOLD.darkened(0.35)
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5, y + 0.5) \
				.distance_to(center)
			if d <= 12.0 and d >= 8.5:
				img.set_pixel(x, y, ring)
			elif chosen and d <= 5.0:
				img.set_pixel(x, y, Palette.CREAM)
	var tex := ImageTexture.create_from_image(img)
	_radio_icons[chosen] = tex
	return tex


static var _switch_icons := {}


## One switch face, drawn once per state: rounded track,
## gold rim, knob left and cream when off, right and
## gold when on. Disabled dims both, state still reads.
static func _switch_icon(on: bool,
		disabled: bool) -> ImageTexture:
	var key := "%s/%s" % [on, disabled]
	if _switch_icons.has(key):
		return _switch_icons[key]
	var w := 56
	var h := 30
	var img := Image.create(w, h, false,
		Image.FORMAT_RGBA8)
	var track := Palette.GOLD if on \
		else Color(Palette.DEEP_INDIGO, 0.95)
	var rim := Palette.BRIGHT_GOLD if on else Palette.GOLD
	var knob := Palette.CREAM if on else Palette.MUTED_CREAM
	if disabled:
		track = Color(track, 0.45)
		rim = Color(rim, 0.45)
		knob = Color(knob, 0.55)
	var knob_c := Vector2(w - h * 0.5 if on else h * 0.5,
		h * 0.5)
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			# Rounded track: distance to the spine segment.
			var spine := Vector2(clampf(p.x, h * 0.5,
				w - h * 0.5), h * 0.5)
			var d := p.distance_to(spine)
			if d > h * 0.5:
				continue
			var color := rim if d > h * 0.5 - 3.0 else track
			if p.distance_to(knob_c) <= h * 0.5 - 6.0:
				color = knob
			img.set_pixel(x, y, color)
	var tex := ImageTexture.create_from_image(img)
	_switch_icons[key] = tex
	return tex


## Apply the resource to every consumer now: frame cap
## and buses, the live cache every row reader pays,
## quality tier, UiSound gain, and scene air under the
## Reduce motion cap. Save/Close and live preview share
## this one path, so previewed truth is saved truth.
static func _apply_live(host: Node, res: Resource) -> void:
	res.apply()
	SettingsLive.adopt(res)
	# Quality dresses bodies already on screen when the
	# tier actually moves, like Camera distance below:
	# re-pin alone only dressed the next body built, so
	# the row changed nothing visible until the next
	# scene. Gated on the move; slider ticks cost nothing.
	if CreatureBody.repin_quality():
		CreatureBody.refresh_skins(host)
		# Your body stands on the same screen and its
		# geometry tier is baked at build, so skins
		# alone left you at the old tier until the
		# next scene. Rebuild in place, pose kept.
		for node in host.find_children("PlayerAvatar",
				"Node3D", true, false):
			if node.has_method("refresh_quality"):
				node.call("refresh_quality")
	var sound = host.get_node_or_null("/root/UiSound")
	if sound != null and sound.settings != null:
		# Live only: preview and applied move the gain,
		# Save/Close persist it with the extra rows.
		# set_volume here wrote the own file on every
		# preview tick, splitting SFX from every row
		# that only lands on save.
		sound.settings.set_volume_live(res.sfx_volume)
	_refresh_air(host)
	# Camera distance previews like volume: the resource
	# adopted above only moves a camera when the host
	# reapplies it, and hosts did that on Close, so
	# dragging the row showed nothing until the panel
	# left. Farm, map, and battle hosts carry
	# _apply_camera; title, roster, and lab have no
	# camera row to move.
	if host.has_method("_apply_camera"):
		host.call("_apply_camera")


## Copy widget intent into the resource and apply it,
## without writing the file: Close/Back/Save still own
## persistence, preview only makes the row audible and
## visible while the player is choosing it.
static func _preview(host: Node, panel: Control,
		res: Resource) -> void:
	res.sfx_volume = panel._sfx.value
	res.music_volume = panel._music.value
	res.sensitivity = panel._sens.value
	res.camera_distance = panel._dist.value
	res.quality = panel._quality.selected
	res.reduce_motion = panel._motion.button_pressed
	res.frame_cap = panel._frames.get_selected_id()
	_apply_live(host, res)


## Pure: the release tone for a volume row. SFX speaks
## in the button click's voice and pays the SFX slider;
## Music speaks in a held note and pays only the Music
## slider, so each row is judged on its own gain.
static func preview_tone(music: bool) -> Dictionary:
	if music:
		return {"freq": 660.0, "dur": 0.18, "slide": -60.0,
			"music": true}
	return {"freq": 620.0, "dur": 0.06, "slide": 140.0,
		"music": false}


## Pure: the buzz a Vibration press previews. On pays
## the confirmed-march 30ms, the game's short yes; off
## pays nothing, so the press that stops the buzz never
## buzzes.
static func vibration_preview_ms(on: bool) -> int:
	return 30 if on else 0


static func _play_preview_tone(host: Node, music: bool) -> void:
	var sound = host.get_node_or_null("/root/UiSound")
	if sound == null or not sound.has_method("play_tone"):
		return
	var tone := preview_tone(music)
	sound.play_tone(float(tone["freq"]), float(tone["dur"]),
		float(tone["slide"]), "sine", -16.0, 0.214,
		bool(tone["music"]))


## The Air row reads effective truth: saved mode under
## the Reduce motion cap, cap named when it bites.
static func _air_word(host: Node, res: Resource) -> String:
	return SettingsLive.air_word_for(
		_own(host).weather_air, bool(res.reduce_motion))


## Plain toggle word; sound_word's percent duplicates
## the SFX slider and goes stale while it drags.
static func _sound_word(own: Resource) -> String:
	return "Sound: Off" if own.muted else "Sound: On"


static func _vibration_word(own: Resource) -> String:
	return "Vibration: On" if own.vibration \
		else "Vibration: Off"


## Rebuild every live air node under the host with the
## own resource's live mode under the Reduce motion
## cap, not the file: a failed Air or Reset write
## flips the label and the resource at once, and air
## reading the file kept the old mode under the new
## word. Locked explicit modes refuse inside.
static func _refresh_air(host: Node) -> void:
	var mode := SettingsLive.air_mode_for(
		_own(host).weather_air, SettingsLive.reduce_motion())
	for node in host.find_children("WeatherAir", "Node3D",
			true, false):
		if node.has_method("refresh_mode"):
			node.refresh_mode(mode)
		elif node.has_method("refresh_saved_mode"):
			node.refresh_saved_mode()


## One extra-row press, answered whole: the row-change
## seam first (Save face restated, failed exit disarmed),
## then a failed own-file write says Save failed over
## it. The label already flipped live; without this the
## press looked saved and reverted next launch.
static func _note_extra_press(panel: Control,
		landed: bool) -> void:
	panel.note_row_changed()
	if not landed:
		panel.note_save_failed()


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
