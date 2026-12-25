extends RefCounted
## Buttons match the artwork (Micheal, 2026-12-25):
## indigo stone, gold border, cream text, pressed
## gold, disabled dim stone. One scheme every scene,
## same indigo/gold as plates, logo, and card frame.


static func apply(button: Button) -> Button:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.13, 0.14, 0.30, 0.96)
	normal.border_color = Color(0.78, 0.62, 0.30)
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(12)
	normal.set_content_margin_all(10)
	normal.shadow_color = Color(0, 0, 0, 0.45)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0, 2)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.19, 0.20, 0.42, 0.98)
	hover.border_color = Color(0.95, 0.78, 0.38)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.55, 0.42, 0.16, 0.98)
	pressed.border_color = Color(1.0, 0.85, 0.45)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.16, 0.16, 0.22, 0.85)
	disabled.border_color = Color(0.42, 0.38, 0.30, 0.8)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color",
		Color(1.0, 0.96, 0.86))
	button.add_theme_color_override("font_hover_color",
		Color(1.0, 0.98, 0.92))
	button.add_theme_color_override("font_pressed_color",
		Color(1.0, 0.98, 0.92))
	button.add_theme_color_override("font_disabled_color",
		Color(0.62, 0.60, 0.55))
	button.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.7))
	button.add_theme_constant_override("shadow_offset_x", 1)
	button.add_theme_constant_override("shadow_offset_y", 1)
	return button
