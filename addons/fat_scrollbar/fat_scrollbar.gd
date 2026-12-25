class_name FatScrollbarToolkit
extends RefCounted
## Fat-finger scrollbar toolkit: every settings scroll
## gets a thumb-sized bar. Engine default is a thin
## fingernail target a thumb cannot reliably grab.
## One helper so every screen matches: 48px wide,
## bright grabber, dark track, pressed state distinct.
## Width and colors are caller config (opts) with
## tuned defaults. No singleton. Install: one preload
## line, FatScrollbarToolkit.apply(scroll).

const WIDTH := 48.0
const GUTTER := 56


## Style a scroll container's vertical bar fat and
## return the bar. opts keys (all optional): track,
## grabber, grabber_highlight, grabber_pressed
## (Colors), corner (px), margin (px).
static func apply(scroll: ScrollContainer,
		width: float = WIDTH,
		opts: Dictionary = {}) -> VScrollBar:
	if scroll == null:
		return null
	var bar := scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = width
	bar.add_theme_stylebox_override("scroll", _style(
		opts.get("track", Color(0.10, 0.11, 0.15, 0.9)),
		opts))
	bar.add_theme_stylebox_override("grabber", _style(
		opts.get("grabber",
			Color(0.55, 0.62, 0.75, 0.95)), opts))
	bar.add_theme_stylebox_override(
		"grabber_highlight", _style(
		opts.get("grabber_highlight",
			Color(0.75, 0.82, 0.95, 1.0)), opts))
	bar.add_theme_stylebox_override(
		"grabber_pressed", _style(
		opts.get("grabber_pressed",
			Color(1.0, 0.8, 0.25, 1.0)), opts))
	return bar


## Fat bar + always shown + reserved gutter inside the
## scroll, so rows never run under the bar or reflow
## mid-tap when content grows. Content must not be
## parented yet; wrap owns adding it. Returns false
## on null input, true once wrapped.
static func wrap(scroll: ScrollContainer,
		content: Control,
		gutter: int = GUTTER) -> bool:
	if scroll == null or content == null:
		return false
	scroll.horizontal_scroll_mode = \
		ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = \
		ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	apply(scroll)
	content.size_flags_horizontal = \
		Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.add_theme_constant_override(
		"margin_right", gutter)
	margin.size_flags_horizontal = \
		Control.SIZE_EXPAND_FILL
	margin.add_child(content)
	scroll.add_child(margin)
	return true


static func _style(color: Color,
		opts: Dictionary) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(
		int(opts.get("corner", 12)))
	var m := float(opts.get("margin", 6))
	style.content_margin_left = m
	style.content_margin_right = m
	style.content_margin_top = m
	style.content_margin_bottom = m
	return style
