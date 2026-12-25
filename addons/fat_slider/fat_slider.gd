class_name FatSliderToolkit
extends RefCounted
## Fat-finger slider toolkit: every slider in the UI
## gets a thumb-sized grabber and a thick track.
## Engine default grabber is a fingernail target.
## One helper so every screen matches. Colors and
## sizes are caller config (opts) with tuned defaults.
## No singleton. Install: one preload line,
## FatSliderToolkit.apply(slider).

const HEIGHT := 56.0
const GRABBER := 44
static var _grabber_tex: ImageTexture
static var _grabber_hot_tex: ImageTexture


static func _disc(size: int, fill: Color,
		rim: Color) -> ImageTexture:
	var img := Image.create(size, size, false,
		Image.FORMAT_RGBA8)
	var c := size * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x - c + 0.5,
				y - c + 0.5).length() / c
			if d <= 1.0:
				img.set_pixel(x, y,
					rim if d > 0.78 else fill)
	return ImageTexture.create_from_image(img)


## Style a slider fat. opts keys (all optional):
## grabber (px), fill, rim, hot_fill, hot_rim,
## track, area, area_hot (Colors), corner (px),
## track_margin (px). Default colors reuse cached
## grabber textures; custom colors build fresh ones.
static func apply(slider: HSlider,
		height: float = HEIGHT,
		opts: Dictionary = {}) -> HSlider:
	if slider == null:
		return slider
	var grabber := int(opts.get("grabber", GRABBER))
	var fill: Color = opts.get("fill",
		Color(0.92, 0.85, 0.66, 1.0))
	var rim: Color = opts.get("rim",
		Color(0.48, 0.35, 0.22, 1.0))
	var hot_fill: Color = opts.get("hot_fill",
		Color(1.0, 0.8, 0.25, 1.0))
	var hot_rim: Color = opts.get("hot_rim",
		Color(0.55, 0.38, 0.10, 1.0))
	var tex: ImageTexture
	var hot_tex: ImageTexture
	if opts.is_empty():
		if _grabber_tex == null:
			_grabber_tex = _disc(GRABBER,
				Color(0.92, 0.85, 0.66, 1.0),
				Color(0.48, 0.35, 0.22, 1.0))
			_grabber_hot_tex = _disc(GRABBER + 8,
				Color(1.0, 0.8, 0.25, 1.0),
				Color(0.55, 0.38, 0.10, 1.0))
		tex = _grabber_tex
		hot_tex = _grabber_hot_tex
	else:
		tex = _disc(grabber, fill, rim)
		hot_tex = _disc(grabber + 8, hot_fill, hot_rim)
	slider.custom_minimum_size.y = maxf(
		slider.custom_minimum_size.y, height)
	var corner := int(opts.get("corner", 8))
	var margin := float(opts.get("track_margin", 8))
	var track := StyleBoxFlat.new()
	track.bg_color = opts.get("track",
		Color(0.10, 0.11, 0.15, 0.9))
	track.set_corner_radius_all(corner)
	track.content_margin_top = margin
	track.content_margin_bottom = margin
	slider.add_theme_stylebox_override("slider", track)
	var area := StyleBoxFlat.new()
	area.bg_color = opts.get("area",
		Color(0.55, 0.62, 0.45, 0.95))
	area.set_corner_radius_all(corner)
	area.content_margin_top = margin
	area.content_margin_bottom = margin
	slider.add_theme_stylebox_override(
		"grabber_area", area)
	var hot := area.duplicate() as StyleBoxFlat
	hot.bg_color = opts.get("area_hot",
		Color(1.0, 0.8, 0.25, 1.0))
	slider.add_theme_stylebox_override(
		"grabber_area_highlight", hot)
	slider.add_theme_icon_override("grabber", tex)
	slider.add_theme_icon_override(
		"grabber_highlight", hot_tex)
	slider.add_theme_icon_override(
		"grabber_disabled", tex)
	return slider
