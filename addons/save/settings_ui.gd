extends Control
## Change the settings in game. bind(settings), open(), close().
## Save writes the file and emits applied even when the write
## fails, so the game re-applies values that may not have saved.
## The locale buttons emit locale_requested; the game owns the Localizer.

signal closed
signal applied
signal locale_requested(code: String)
signal controls_requested

const FatScrollbar := preload("res://addons/fat_scrollbar/fat_scrollbar.gd")
const FatSlider := preload(
	"res://addons/fat_slider/fat_slider.gd")

var _settings: Resource
var _sfx: HSlider
var _music: HSlider
var _sens: HSlider
var _dist: HSlider
var _quality: OptionButton
var _lobby: OptionButton
var _scheme: OptionButton
var _frames: OptionButton
var _motion: CheckButton
var _save_button: Button
## A failed save on an exit press arms the next exit:
## the first press stays and says Save failed, the
## second leaves anyway, so a full disk can warn the
## player but never trap them in Settings.
var _exit_armed := false
## Test seam: empty pays the resource's own path.
var _save_path := ""
## Extra rows may persist to a second file on their own
## press (Sound/Vibration/Air). Save and every exit pay
## this retry too, or a failed extra write reverts next
## launch under a Saved face that never touched it.
var _extra_save: Callable
var _panel: PanelContainer
var _box: VBoxContainer
var _scroll: ScrollContainer
## Slider -> [value Label, format word]. A slider with
## no readout cannot be read plain: 80 and 85 percent
## look the same on the track, and the player setting
## sensitivity or camera distance is guessing.
var _value_labels := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(_panel)
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	# Focus scrolls into view: on a short screen the
	# fit floor leaves rows below the fold, and a
	# keyboard or pad player stepping focus to Close
	# landed on a button the scroll never showed.
	scroll.follow_focus = true
	_panel.add_child(scroll)
	var box := VBoxContainer.new()
	_box = box
	# Reserved gutter: rows never run under the fat bar
	# when it appears on a short screen (privacy text did).
	FatScrollbar.wrap(scroll, box)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var header := HBoxContainer.new()
	box.add_child(header)
	var back := Button.new()
	back.name = "Back"
	back.text = "< Back"
	back.pressed.connect(close)
	header.add_child(back)
	var title := Label.new()
	title.name = "Title"
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	# Back takes its width on the left and nothing
	# balanced it, so the title centered in the space
	# Back left, visibly right of the panel center.
	# A spacer matching Back centers it on the panel;
	# _apply_sizes keeps the pair equal at every fit.
	var spacer := Control.new()
	spacer.name = "HeaderSpacer"
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(spacer)
	var controls := Button.new()
	controls.name = "Controls"
	controls.text = "Controls / Key Bindings"
	controls.pressed.connect(func(): controls_requested.emit())
	box.add_child(controls)
	_sfx = _slider(box, "SFX volume", 0.0, 1.0, 0.05,
		"percent", "SfxValue")
	_music = _slider(box, "Music volume", 0.0, 1.0, 0.05,
		"percent", "MusicValue")
	_sens = _slider(box, "Sensitivity", 0.25, 2.0, 0.05,
		"times", "SensitivityValue")
	_dist = _slider(box, "Camera distance", 6.0, 30.0, 0.5,
		"plain", "CameraValue")
	var qrow := HBoxContainer.new()
	box.add_child(qrow)
	var qlabel := Label.new()
	qlabel.text = "Quality"
	qlabel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qrow.add_child(qlabel)
	_quality = OptionButton.new()
	# Player words climb: the lowest tier's internal
	# name is "best", but "Best quality" under Ultra
	# and Maximum read as the top of the row.
	_quality.add_item("High quality", 0)
	_quality.add_item("Ultra quality", 1)
	_quality.add_item("Maximum quality", 2)
	qrow.add_child(_quality)
	# No difficulty row here, hidden or otherwise: the
	# Matches slider owns difficulty and meta.difficulty
	# is the one truth (round seventeen).
	var lobby_row := HBoxContainer.new()
	lobby_row.visible = false
	box.add_child(lobby_row)
	var lobby_label := Label.new()
	lobby_label.text = "Lobby stages"
	lobby_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lobby_row.add_child(lobby_label)
	_lobby = OptionButton.new()
	_lobby.add_item("5 stages", 5)
	_lobby.add_item("10 stages", 10)
	_lobby.add_item("25 stages", 25)
	lobby_row.add_child(_lobby)
	var srow := HBoxContainer.new()
	# Hidden until a reader applies the scheme: a
	# visible High contrast promise nothing keeps is
	# worse than no row (round eighteen).
	srow.visible = false
	box.add_child(srow)
	var slabel := Label.new()
	slabel.text = "UI color scheme"
	slabel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srow.add_child(slabel)
	_scheme = OptionButton.new()
	_scheme.add_item("Default", 0)
	_scheme.add_item("High contrast", 1)
	_scheme.add_item("Warm", 2)
	_scheme.add_item("Cool", 3)
	srow.add_child(_scheme)
	var frow := HBoxContainer.new()
	box.add_child(frow)
	var flabel := Label.new()
	flabel.text = "Frame cap"
	flabel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frow.add_child(flabel)
	_frames = OptionButton.new()
	_frames.name = "FrameCap"
	_frames.add_item("30 frames", 30)
	_frames.add_item("60 frames", 60)
	_frames.add_item("Max frames", 0)
	frow.add_child(_frames)
	_motion = CheckButton.new()
	_motion.text = "Reduce motion"
	box.add_child(_motion)
	var lrow := HBoxContainer.new()
	lrow.visible = false
	box.add_child(lrow)
	var llabel := Label.new()
	llabel.text = "Language"
	llabel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lrow.add_child(llabel)
	var en := Button.new()
	en.text = "English"
	en.pressed.connect(func(): locale_requested.emit("en"))
	lrow.add_child(en)
	var es := Button.new()
	es.text = "Español"
	es.pressed.connect(func(): locale_requested.emit("es"))
	lrow.add_child(es)
	var save := Button.new()
	save.name = "Save"
	save.text = "Save"
	_save_button = save
	# Save answered with a click only: with Sound Off
	# the press showed nothing at all, and a failed
	# write looked exactly like a saved one. The button
	# says what happened until a row changes again.
	save.pressed.connect(func() -> void:
		save.text = save_word(_save()))
	box.add_child(save)
	for slider in [_sfx, _music, _sens, _dist]:
		slider.value_changed.connect(
			func(_v: float) -> void: note_row_changed())
	for option in [_quality, _lobby, _scheme, _frames]:
		option.item_selected.connect(
			func(_i: int) -> void: note_row_changed())
	_motion.toggled.connect(func(_on: bool) -> void:
		note_row_changed())
	var reset := Button.new()
	reset.name = "Reset"
	reset.text = "Reset to Defaults"
	# Reset changes every row at once, so it pays the
	# row-change seam too: _refresh restated Save's face
	# but left a failed exit armed, and Close after
	# Reset left over a failed write of the reset values
	# with no warning.
	reset.pressed.connect(func() -> void:
		var landed: bool = _settings.reset(_save_path)
		_refresh()
		note_row_changed()
		# Reset persists on its press like the extra
		# rows, so its failed write answers at once
		# over the plain face _refresh restated; the
		# exit stays unarmed, Close retries and holds
		# once before leaving.
		if not landed:
			note_save_failed()
		applied.emit())
	box.add_child(reset)
	var close_button := Button.new()
	close_button.name = "Close"
	close_button.text = "Close"
	close_button.pressed.connect(close)
	box.add_child(close_button)
	_apply_scale()
	get_viewport().size_changed.connect(_apply_scale)

## Extra rows (cooldown display) live in the scroll box before
## Save, not floating absolute outside the panel.
func add_extra_row(row: Control) -> void:
	_box.add_child(row)
	_box.move_child(row, _box.get_child_count() - 4)
	_apply_scale.call_deferred()

## A row changed after Save answered: restate the
## action word and disarm a failed exit, so the next
## exit retries the write instead of leaving over a
## change no save ever answered for. Extra rows the
## factory adds pay this same seam; restating only
## the button face left their changes armed to leave.
func note_row_changed() -> void:
	if _save_button != null:
		_save_button.text = "Save"
	_exit_armed = false


## The factory's extra rows persist on their press;
## their retry rides Save and every exit through here.
func set_extra_save(retry: Callable) -> void:
	_extra_save = retry


## An extra row's own write failed on its press: say so
## on the Save face at once, label flip or not. The
## exit stays unarmed, so Close retries the write and
## holds once like any failed save before leaving.
func note_save_failed() -> void:
	if _save_button != null:
		_save_button.text = save_word(false)


func bind(settings: Resource) -> void:
	_settings = settings
	_refresh()

func open() -> void:
	_exit_armed = false
	visible = true
	# Start at the top row every open: the scroll
	# position survived Close, so a player who scrolled
	# to Close on a short screen reopened mid-list with
	# the first rows above the fold, no sign they exist.
	if _scroll != null:
		_scroll.scroll_vertical = 0
		_scroll.scroll_horizontal = 0
	_refresh()
	# Fit against real layout: while hidden, wrapped
	# labels measure phantom heights and shrink every row.
	_apply_scale()

## True when the panel actually left. Save answered on
## its face, but every exit swallowed the same failure:
## Close, Back, and the Title door hid the panel exactly
## as if the write had landed, and the rows silently
## reverted next launch. A failed exit now stays open
## reading Save failed; pressing an exit again leaves
## anyway (values already applied live), so the warning
## can never become a trap. Hosts that move on after
## close() must respect a false.
func close() -> bool:
	# Back/Close saves too: slider state is the player's intent,
	# never silently dropped for want of the Save button.
	if not _save() and not _exit_armed:
		_exit_armed = true
		if _save_button != null:
			_save_button.text = save_word(false)
		return false
	_exit_armed = false
	visible = false
	closed.emit()
	return true

## Pure: one slider value in plain words. Percent for
## volumes, times for sensitivity, one decimal for
## camera distance; junk reads as no value, never a
## made-up number.
static func value_word(value: float, format: String) -> String:
	if not is_finite(value):
		return "--"
	match format:
		"percent":
			return "%d%%" % int(round(value * 100.0))
		"times":
			return "%.2fx" % value
	return "%.1f" % value


func _slider(box: VBoxContainer, text: String, low: float,
		high: float, step: float, format := "plain",
		value_name := "") -> HSlider:
	var row := HBoxContainer.new()
	box.add_child(row)
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.custom_minimum_size = Vector2(240, 0)
	FatSlider.apply(slider)
	row.add_child(slider)
	# The readout rides the drag live, so the number the
	# player leaves on is the number they saw leaving.
	var value_label := Label.new()
	if value_name != "":
		value_label.name = value_name
	value_label.text = value_word(slider.value, format)
	value_label.horizontal_alignment = \
		HORIZONTAL_ALIGNMENT_RIGHT
	value_label.custom_minimum_size = Vector2(76, 0)
	row.add_child(value_label)
	_value_labels[slider] = [value_label, format]
	slider.value_changed.connect(func(v: float) -> void:
		value_label.text = value_word(v, format))
	return slider

func _refresh() -> void:
	if _settings == null:
		return
	# Silent setters: refresh restates saved truth, it is
	# not the player choosing a row. Signaling setters
	# fired the game's live preview mid-refresh, copying
	# the still-stale quality/frame/motion widgets back
	# over the resource, so Reset left those rows live on
	# their pre-reset values until Close. Readouts below
	# restate themselves; applied owns live truth.
	_sfx.set_value_no_signal(_settings.sfx_volume)
	_music.set_value_no_signal(_settings.music_volume)
	_sens.set_value_no_signal(_settings.sensitivity)
	_dist.set_value_no_signal(_settings.camera_distance)
	_quality.selected = clampi(_settings.quality, 0, 2)
	_lobby.selected = [5, 10, 25].find(_settings.lobby_stages) if _settings.lobby_stages in [5, 10, 25] else 0
	_motion.set_pressed_no_signal(_settings.reduce_motion)
	_scheme.selected = clampi(_settings.ui_scheme, 0, 3)
	_frames.selected = [30, 60, 0].find(_settings.frame_cap) if _settings.frame_cap in [30, 60, 0] else 0
	# Readouts restate saved truth on every open and
	# reset, even where a slider value did not move
	# and value_changed never fired.
	for slider in _value_labels:
		var entry: Array = _value_labels[slider]
		(entry[0] as Label).text = value_word(
			(slider as HSlider).value, String(entry[1]))
	# Open and Reset restate the action word: the rows
	# read saved truth again, last press's answer is over.
	if _save_button != null:
		_save_button.text = "Save"

## Pure: the Save button's answer. A failed write reads
## failed in plain words, never dressed as saved.
static func save_word(ok: bool) -> String:
	return "Saved" if ok else "Save failed"


func _save() -> bool:
	if _settings == null:
		return false
	_settings.sfx_volume = _sfx.value
	_settings.music_volume = _music.value
	_settings.sensitivity = _sens.value
	_settings.camera_distance = _dist.value
	_settings.quality = _quality.selected
	_settings.lobby_stages = _lobby.get_selected_id()
	_settings.reduce_motion = _motion.button_pressed
	_settings.ui_scheme = _scheme.selected
	_settings.frame_cap = _frames.get_selected_id()
	var ok: bool = _settings.save(_save_path) \
		if _save_path != "" else _settings.save()
	if _extra_save.is_valid():
		ok = bool(_extra_save.call()) and ok
	# A write that lands disarms the failed exit: the
	# arm outlived a successful Save, so a later write
	# failure let Close leave over rows no warning
	# ever answered for.
	if ok:
		_exit_armed = false
	applied.emit()
	return ok

func _apply_scale() -> void:
	var vp := get_viewport_rect().size
	# Settings only: landscape cap 1x. UiScale 2.0 flat made fonts
	# 44, buttons 320x112, panel 1280 wide, the zoomed 3x look.
	var f: float = minf(UiScale.factor(vp), maxf(1.0, vp.y / 720.0))
	_apply_sizes(f)
	_fit_panel.call_deferred(vp, f)


## Pure: the row gap at a fit factor. Rows and fonts
## shrink on a short screen but the gap between them
## stayed 4, fourteen fixed gaps the shrink could not
## reclaim: off-title landscape (one Title Screen row
## title does not carry) hit the 0.65 floor still 5px
## past the scroll area, Close clipped at the fold
## under a full-height scrollbar slab. Gaps pay the
## same factor as rows; full size keeps the authored 4.
static func separation_for(f: float) -> int:
	if not is_finite(f):
		return 4
	return maxi(2, int(round(4.0 * f)))


func _apply_sizes(f: float) -> void:
	if _box:
		_box.add_theme_constant_override(
			"separation", separation_for(f))
	for label in find_children("*", "Label", true, false):
		# The privacy footnote rests below the rows in
		# muted ink, but sizing every label alike left
		# its small print at full row size, three lines
		# competing with the controls. Footnote words
		# run smaller, like the title footer's.
		var size := 32 if label.name == "Title" \
			else 17 if label.name == "PrivacySummary" \
			else 22
		label.add_theme_font_size_override("font_size", int(size * f))
	for button in find_children("*", "Button", true, false):
		button.custom_minimum_size = Vector2(160 * f, 56 * f)
		button.add_theme_font_size_override("font_size", int(22 * f))
	# The header spacer pays Back's width at every fit,
	# or the title drifts off center again on the short
	# screens where rows shrink.
	var spacer := find_child("HeaderSpacer", true, false) \
		as Control
	if spacer != null:
		spacer.custom_minimum_size = Vector2(160 * f, 0)
	for check in find_children("*", "CheckButton", true, false):
		check.custom_minimum_size = Vector2(160 * f, 56 * f)
		check.add_theme_font_size_override("font_size", int(22 * f))
	# OptionButton is the third BaseButton sibling: the
	# Button and CheckButton loops walked past Quality
	# and Frame cap, so their words stayed default size
	# while every row around them shrank to fit a short
	# screen, and the unshrunk rows fed the overflow.
	# One shared width wider than either longest word
	# ("Maximum quality"): sized to their own words,
	# the sibling dropdowns ragged their left edges
	# against each other while every other row aligned.
	# Width pays the panel scale, not the fit shrink:
	# landscape shrinks row height and fonts to fit
	# the height, but the panel width never shrinks,
	# and a width paying the shrink fell back under
	# each dropdown's own longest word and ragged again.
	for option in find_children("*", "OptionButton", true, false):
		option.custom_minimum_size = Vector2(
			320 * maxf(f, 1.0), 56 * f)
		option.add_theme_font_size_override(
			"font_size", int(22 * f))
	for slider in find_children("*", "HSlider", true, false):
		slider.custom_minimum_size = Vector2(240 * f, 56 * f)
	for slider in _value_labels:
		(_value_labels[slider][0] as Label) \
			.custom_minimum_size = Vector2(76 * f, 0)

## Size the panel to the content, clamped to the viewport.
## Short screens (landscape) shrink rows and fonts until
## every row fits without scrolling: Close below the fold
## is not a settings surface (TODO 1). Width keeps the
## unshrunk scale so wrapped text does not re-inflate the
## height it just saved. Floor 0.65: below that the fat
## bar takes over and scrolls, gutter already reserved.
func _fit_panel(vp: Vector2, f: float) -> void:
	var w := minf(640.0 * f, vp.x - 24.0)
	var style := _panel.get_theme_stylebox("panel")
	var mx := style.get_content_margin(SIDE_LEFT) \
		+ style.get_content_margin(SIDE_RIGHT)
	var my := style.get_content_margin(SIDE_TOP) \
		+ style.get_content_margin(SIDE_BOTTOM)
	# Measure the list at the panel width, so wrapped labels do not inflate
	# the height by measuring at their narrowest.
	if _box:
		_box.custom_minimum_size = Vector2(
			w - FatScrollbar.GUTTER - mx, 0)
		# A wrapped label measures at its narrowest before
		# first layout: pin direct-child labels to the box
		# width or their phantom height shrinks every row.
		for child in _box.get_children():
			if child is Label and child.autowrap_mode \
					!= TextServer.AUTOWRAP_OFF:
				child.custom_minimum_size.x = \
					w - FatScrollbar.GUTTER - mx
	var avail := vp.y - 24.0 - my
	var content := _box.get_combined_minimum_size() if _box else Vector2.ZERO
	# Separations and wrapped lines do not scale with the
	# rows, so one proportional shrink under-shoots:
	# iterate against the measured height. Near the fit
	# each pass reclaims only about a percent, and four
	# passes stopped 3px short in landscape once the
	# privacy footnote shrank to small print and the
	# first shrink landed higher; iterate to the fit
	# or the floor, not to a count that can run out.
	var cur := f
	for i in 16:
		if content.y <= avail or cur <= 0.65:
			break
		var shrunk := maxf(0.65, cur * avail / content.y * 0.99)
		if shrunk >= cur:
			break
		cur = shrunk
		_apply_sizes(cur)
		content = _box.get_combined_minimum_size()
	var h := minf(content.y + my, vp.y - 24.0)
	h = maxf(h, minf(120.0 * f, avail))
	_panel.offset_left = -w / 2.0
	_panel.offset_right = w / 2.0
	_panel.offset_top = -h / 2.0
	_panel.offset_bottom = h / 2.0
