class_name UiScale
## One rule for every screen: portrait is 1x, landscape is 2x. Buttons and
## menus read this so a phone held sideways gets controls big enough to hit.
## A phone in portrait is already fine at 1x.
##
## Leaf module (gap closure row 5): no dependencies, copy this folder
## alone. Addons outside ui preload this file directly instead of
## coupling to the whole ui addon for one rule.
##
## Junk sizes read as portrait, never as landscape or NAN: a NAN,
## INF, zero, or negative dimension is not a screen. Junk tuning
## likewise falls back to the shipped defaults instead of handing
## the UI a NAN or negative scale.

static func factor(size: Vector2) -> float:
	if not _sane(size.x) or not _sane(size.y):
		return 1.0
	return 2.0 if size.x > size.y else 1.0

static func _sane(value: float) -> bool:
	return is_finite(value) and value > 0.0

## Touch layout scale, one home: authored for a
## 720p short side, clamped so tiny and huge
## viewports stay usable. Base and clamps are
## caller params at shipped defaults. A junk base
## (NAN, INF, zero, negative) reads as 720, junk
## clamps read as the shipped 0.55/1.6, an inverted
## clamp pair reads low..high, and a junk size
## reads as the base size (factor 1, clamped).
static func layout_factor(size: Vector2,
		base: float = 720.0, lo: float = 0.55,
		hi: float = 1.6) -> float:
	var clean_base := base if _sane(base) else 720.0
	var clean_lo := maxf(lo, 0.0) if is_finite(lo) else 0.55
	var clean_hi := hi if _sane(hi) else 1.6
	if clean_hi < clean_lo:
		var swap := clean_lo
		clean_lo = clean_hi
		clean_hi = swap
	var short := minf(size.x, size.y)
	if not _sane(short):
		# INF is a huge viewport, not junk: it clamps to hi.
		# NAN/zero/negative is no screen: base size.
		short = clean_base * clean_hi \
			if short == INF else clean_base
	return clampf(short / clean_base, clean_lo, clean_hi)
