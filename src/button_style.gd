extends RefCounted

const Palette = preload("res://src/palette.gd")
const UiMotion = preload("res://src/ui_motion.gd")
## Buttons match the artwork (Micheal, 2026-12-25):
## indigo stone, gold border, cream text, pressed
## gold, disabled dim stone. One scheme every scene,
## same indigo/gold as plates, logo, and card frame.


static func apply(button: Button) -> Button:
	_style(button)
	return button


## Option and check rows wear the same scheme: they are
## BaseButton siblings of Button, so the Settings Quality,
## Frame cap, and Reduce motion rows stayed plain default
## while every Button around them wore indigo and gold.
static func apply_base(button: BaseButton) -> BaseButton:
	_style(button)
	return button


static func _style(button: BaseButton) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(Palette.INDIGO_STONE, 0.96)
	normal.border_color = Palette.GOLD
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(12)
	normal.set_content_margin_all(10)
	normal.shadow_color = Color(0, 0, 0, 0.45)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0, 2)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(Palette.INDIGO_RAISED, 0.98)
	hover.border_color = Palette.BRIGHT_GOLD
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.55, 0.42, 0.16, 0.98)
	pressed.border_color = Color(1.0, 0.85, 0.45)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Palette.DISABLED_STONE
	disabled.border_color = Color(0.42, 0.38, 0.30, 0.8)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color",
		Palette.CREAM)
	button.add_theme_color_override("font_hover_color",
		Color(1.0, 0.98, 0.92))
	button.add_theme_color_override("font_pressed_color",
		Color(1.0, 0.98, 0.92))
	# Focus and hover-pressed words pay the same bright
	# cream: unpaid, a focused row's words fell back to
	# engine grey-white and a toggled-on row under the
	# finger (Reduce motion) spoke plain white, the one
	# plain ink on an indigo and gold surface. Focus
	# face already pays the hover face above; its words
	# pay the hover words with it.
	button.add_theme_color_override("font_focus_color",
		Color(1.0, 0.98, 0.92))
	button.add_theme_color_override(
		"font_hover_pressed_color", Color(1.0, 0.98, 0.92))
	button.add_theme_color_override("font_disabled_color",
		Palette.MUTED_CREAM.darkened(0.25))
	# Icon states pay with the words: faces and words
	# answered every state, but an icon kept the
	# engine's white hover, pressed, and focus and
	# white at 0.4 alpha disabled, so a disabled
	# Fight icon washed toward the dim face while its
	# words paid muted cream. Bright states pay the
	# hover words, disabled pays the disabled words.
	# Normal stays unpaid white: painted art untinted,
	# and the drawn switch and chevron keep their
	# authored gold at rest.
	for state in ["icon_hover_color",
			"icon_pressed_color", "icon_focus_color",
			"icon_hover_pressed_color"]:
		button.add_theme_color_override(state,
			Color(1.0, 0.98, 0.92))
	button.add_theme_color_override("icon_disabled_color",
		Palette.MUTED_CREAM.darkened(0.25))
	button.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.7))
	button.add_theme_constant_override("shadow_offset_x", 1)
	button.add_theme_constant_override("shadow_offset_y", 1)
	UiMotion.attach_press(button)
