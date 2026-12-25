extends RefCounted
## Greyscale patterns made in code, tinted by albedo. No image files.
## Same kind, same pixels, every run: grain is deterministic tileable
## value noise (wrapped hash lattice), never a shared RNG stream, so
## call order cannot change a pattern and mipmaps settle instead of
## shimmering the way per-pixel white noise did.
## Every pattern is built from modulo coordinates and periodic noise,
## so it tiles seamlessly in both axes. Unknown kinds fall back to
## ground rather than crashing a caller with a typo.
##
## Four quality tiers. "normal" is the shipped 128px set and is
## frozen: its pixels do not change when higher work lands. "best"
## is 256px, the same patterns refined with micro-detail, and is
## frozen too. "ultra" is 512px, the best pattern refined once
## more. "maximum" is 1024px, the ultra pattern refined once
## more, behind set_quality() for a settings toggle. Caches are
## keyed by quality, so flipping back returns the exact objects
## from before; the cost is holding every built tier (about 1.7 MB
## normal, about 6.8 MB best, about 27 MB ultra, about 108 MB
## maximum, all kinds and normals, mipmaps included).

const SIZE := 128
const SIZE_BEST := 256
const SIZE_ULTRA := 512
const SIZE_MAXIMUM := 1024
const KINDS := [
	"brick", "block", "plank", "cloth", "fur", "metal", "ground",
	"stone", "cobble", "grass", "sand", "snow", "dirt", "bark",
	"leaf", "thatch", "scale",
]
## Structural kinds get a normal map; soft kinds would just look
## embossed, so they stay flat and cheaper.
const NORMAL_KINDS := [
	"brick", "block", "stone", "cobble", "plank", "bark",
	"thatch", "scale", "metal",
]
## Base roughness per kind. The pattern texture multiplies it, so
## joints and grain vary the sheen without a second image.
const ROUGHNESS := {
	"brick": 0.92, "block": 0.90, "plank": 0.85, "cloth": 1.0,
	"fur": 1.0, "metal": 0.42, "ground": 0.98, "stone": 0.90,
	"cobble": 0.88, "grass": 0.95, "sand": 1.0, "snow": 0.85,
	"dirt": 1.0, "bark": 0.95, "leaf": 0.90, "thatch": 1.0,
	"scale": 0.85,
}
const NORMAL_STRENGTH := 4.0
const NORMAL_SCALE := 0.35
const NORMAL_SCALE_BEST := 0.5
const NORMAL_STRENGTH_BEST := 5.0
const NORMAL_SCALE_ULTRA := 0.6
const NORMAL_STRENGTH_ULTRA := 6.0
const NORMAL_SCALE_MAXIMUM := 0.7
const NORMAL_STRENGTH_MAXIMUM := 7.0

static var _textures := {}
static var _normals := {}
static var _materials := {}
## Async warm state: worker threads generate Image data (the slow
## GDScript pixel work) in parallel; ImageTexture creation stays on
## the main thread in texture()/poll_async(). Keys are kind|quality,
## normals kind|quality|normal.
static var _async_images := {}
static var _async_tasks := {}
static var _async_mutex := Mutex.new()
static var _base_data := {}  ## kind -> normal-tier pixel data, best base
static var _best_data := {}  ## kind -> best-tier pixel data, ultra base
static var _ultra_data := {}  ## kind -> ultra-tier pixel data, maximum base

## Current tier: "normal" (default, frozen), "best" (frozen),
## "ultra", or "maximum".
static var quality := "normal"


## Settings toggle seam. Anything unrecognised means normal, so a
## stale settings value can never break material creation.
static func set_quality(q: String) -> void:
	quality = q if q in ["best", "ultra", "maximum"] else "normal"


## One dispatch for every generation site, so a tier can never be
## wired in one place and forgotten in another.
static func _make_image(name: String, q: String) -> Image:
	match q:
		"maximum":
			return _make_maximum_image(name)
		"ultra":
			return _make_ultra_image(name)
		"best":
			return _make_best_image(name)
	return _make_normal_image(name)


## Build textures (and normals) for the current tier ahead of use.
## Best-tier generation is hundreds of milliseconds per kind in
## GDScript, so a toggle flip or world load should warm the kinds
## it needs behind a load screen rather than hitch on first sight.
static func warm(kinds: Array = KINDS) -> void:
	for kind in kinds:
		texture(kind)
		normal_texture(kind)


## Queue every kind for parallel generation on worker threads.
## Best warm is seconds of pixel work single-threaded; spread over
## cores it lands during the menu/countdown instead of the opening
## frames (Micheal, 2026-12-13: opening lag on best). Demand for a
## kind still generating waits for that kind only.
## Between stages: release cached textures/materials from
## tiers nobody is using, keep current tier plus the ultra
## stand-in maximum hot-loads from. Disk cache keeps the
## pixels, so a flip back is a decode, not a regeneration.
static func release_stale() -> void:
	var keep := [quality, "ultra"]
	for key in _textures.keys():
		if not keep.has(key.split("|")[1]) or not KINDS.has(key.split("|")[0]):
			_textures.erase(key)
	for key in _normals.keys():
		if not keep.has(key.split("|")[1]) or not KINDS.has(key.split("|")[0]):
			_normals.erase(key)
	for key in _materials.keys():
		if not keep.has(key.split("|")[0]):
			_materials.erase(key)
	_async_mutex.lock()
	for key in _async_images.keys():
		if not keep.has(key.split("|")[1]):
			_async_images.erase(key)
	_async_mutex.unlock()

static func warm_async(kinds: Array = KINDS) -> void:
	for kind in kinds:
		var name := _canonical(kind)
		var key := name + "|" + quality
		_async_mutex.lock()
		var needed: bool = not _textures.has(key) \
			and not _async_images.has(key) and not _async_tasks.has(key)
		_async_mutex.unlock()
		if needed:
			var task := WorkerThreadPool.add_task(
				_generate_async.bind(name, quality), true, "texture " + key)
			_async_mutex.lock()
			_async_tasks[key] = task
			_async_mutex.unlock()


## Disk cache: generation is seconds of GDScript pixel work, PNG
## decode is native and milliseconds. First warm on a device pays
## generation and saves; every opening after that loads. Bump the
## version when a pattern changes. Cache failure is never fatal:
## a missing or corrupt file just regenerates.
## Renamed from user://hero3d_textures/v1 (pack leakage): the old
## folder is simply orphaned, no migration code, because this cache
## is disposable and regenerates on first warm.
const CACHE_DIR := "user://pack_textures/v1"

static func _cached_image(name: String, q: String, normal: bool) -> Image:
	var path := "%s/%s_%s%s.png" % [CACHE_DIR, name, q, "_normal" if normal else ""]
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and img.get_width() > 0:
			img.generate_mipmaps()
			return img
	return null


static func _store_image(name: String, q: String, normal: bool, img: Image) -> void:
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	img.save_png(ProjectSettings.globalize_path("%s/%s_%s%s.png" % [CACHE_DIR, name, q, "_normal" if normal else ""]))


static func _generate_async(name: String, q: String) -> void:
	# Stale tier: quality flipped while this sat in the queue.
	# Bail instead of hogging the pool with work nobody needs;
	# the disk cache still serves it if it was ever generated,
	# and a later warm at this tier re-queues cleanly.
	if q != quality and _cached_image(name, q, false) == null:
		_async_mutex.lock()
		_async_tasks.erase(name + "|" + q)
		_async_mutex.unlock()
		return
	var img := _cached_image(name, q, false)
	if img == null:
		img = _make_image(name, q)
		_store_image(name, q, false, img)
	var normal_img: Image = null
	if NORMAL_KINDS.has(name):
		normal_img = _cached_image(name, q, true)
		if normal_img == null:
			normal_img = _normal_image(img, q)
			_store_image(name, q, true, normal_img)
	_async_mutex.lock()
	_async_images[name + "|" + q] = img
	if normal_img != null:
		_async_images[name + "|" + q + "|normal"] = normal_img
	_async_mutex.unlock()


## Convert finished async images to textures on the main thread.
## Returns how many kinds are still generating.
static func poll_async() -> int:
	_async_mutex.lock()
	var ready: Array = _async_images.keys()
	_async_mutex.unlock()
	var converted := 0
	for key in ready:
		if converted >= 4:
			break
		converted += 1
		if key.ends_with("|normal"):
			var kind: String = key.split("|")[0]
			var q: String = key.split("|")[1]
			if q == quality:
				normal_texture(kind)
		else:
			var kind: String = key.split("|")[0]
			var q: String = key.split("|")[1]
			if q == quality:
				texture(kind)
	_async_mutex.lock()
	var pending := 0
	for key in _async_tasks.keys():
		# Prune finished and stale entries. A completed task id
		# left in the dict, and an id already waited on in
		# _take_async, both turn invalid: is_task_completed then
		# errors every poll, pending never reaches zero, and the
		# warm timer (and its error spam) runs forever, with the
		# shader rig behind it never firing. Unknown kinds and
		# tiers are stale by construction; never ask the pool
		# about an id that cannot be a live texture task.
		var parts: PackedStringArray = key.split("|")
		if parts.size() < 2 or not KINDS.has(parts[0]) or not parts[1] in ["normal", "best", "ultra", "maximum"]:
			_async_tasks.erase(key)
			continue
		if WorkerThreadPool.is_task_completed(_async_tasks[key]):
			_async_tasks.erase(key)
			continue
		# Only the current tier gates readiness. A stale tier's
		# tasks finish in the background and cache their images;
		# flipping quality must not wait on work nobody needs.
		if key.ends_with("|" + quality) or key.ends_with("|" + quality + "|normal"):
			pending += 1
	_async_mutex.unlock()
	return pending


## Take a finished async image for key, waiting for its task if it
## is still running. Null when nothing was queued.
static func _take_async(key: String) -> Image:
	var task_key: String = key.split("|normal")[0] + "|" + key.split("|")[1] \
		if key.ends_with("|normal") else key
	_async_mutex.lock()
	var task: int = int(_async_tasks.get(task_key, -1))
	_async_mutex.unlock()
	if task >= 0 and not WorkerThreadPool.is_task_completed(task):
		WorkerThreadPool.wait_for_task_completion(task)
		# Waiting invalidates the id. Erase it here or poll_async
		# asks the pool about a dead id every tick forever.
		_async_mutex.lock()
		if int(_async_tasks.get(task_key, -1)) == task:
			_async_tasks.erase(task_key)
		_async_mutex.unlock()
	_async_mutex.lock()
	var img: Image = _async_images.get(key, null)
	if img != null:
		_async_images.erase(key)
	_async_mutex.unlock()
	return img


static func material(kind: String, color: Color, scale: float = 0.5, world: bool = true) -> StandardMaterial3D:
	var name := _canonical(kind)
	var effective := "ultra" if quality == "maximum" and not _maximum_ready(name) else quality
	var key := "%s|%s|%s|%.4f|%s" % [effective, name, color.to_html(), scale, world]
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = texture(name)
	# Anisotropic mipmaps: ground and walls are mostly seen at a
	# grazing angle, where plain trilinear smears the pattern out.
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.texture_repeat = true
	mat.roughness = ROUGHNESS[name]
	mat.roughness_texture = mat.albedo_texture
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.metallic = 0.3 if name == "metal" else 0.0
	if NORMAL_KINDS.has(name):
		mat.normal_enabled = true
		mat.normal_texture = normal_texture(name)
		mat.normal_scale = NORMAL_SCALE_MAXIMUM if quality == "maximum" \
				else NORMAL_SCALE_ULTRA if quality == "ultra" \
				else NORMAL_SCALE_BEST if quality == "best" else NORMAL_SCALE
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = world
	mat.uv1_scale = Vector3.ONE * scale
	_materials[key] = mat
	return mat


## Hot load: maximum never blocks demand. Until a maximum
## texture is generated and cached, ultra stands in and the
## warm runs behind the game; the next world build picks
## maximum up. Boot hung on the splash without this
## (2026-12-14).
static func _maximum_ready(name: String) -> bool:
	var key := name + "|maximum"
	if _textures.has(key):
		return true
	_async_mutex.lock()
	var ready: bool = _async_images.has(key)
	_async_mutex.unlock()
	if ready:
		return true
	return FileAccess.file_exists("%s/%s_maximum.png" % [CACHE_DIR, name])

static func texture(kind: String) -> ImageTexture:
	var name := _canonical(kind)
	if quality == "maximum" and not _maximum_ready(name):
		warm_async([name])
		var saved := quality
		quality = "ultra"
		var stand_in := texture(name)
		quality = saved
		return stand_in
	var key := name + "|" + quality
	if _textures.has(key):
		return _textures[key]
	var img := _take_async(key)
	if img == null:
		img = _cached_image(name, quality, false)
	if img == null:
		img = _make_image(name, quality)
		_store_image(name, quality, false, img)
	var tex := ImageTexture.create_from_image(img)
	_textures[key] = tex
	return tex


## The frozen normal tier. This body is the shipped generator; best
## work must not edit it, only sit beside it.
static func _make_normal_image(name: String) -> Image:
	var seed := _seed(name)
	# Noise layers are built once per kind as flat arrays; the shade
	# pass then reads scalars instead of hashing per pixel per octave.
	var coarse := _layer(4, 4, seed, 3)
	var mid := _layer(8, 8, seed + 17, 2)
	var fine := _layer(32, 32, seed + 31, 1)
	var streak_v := PackedFloat32Array()
	var streak_h := PackedFloat32Array()
	if name in ["fur", "bark", "grass", "thatch"]:
		streak_v = _layer(32, 4, seed + 47, 2)
	if name in ["plank", "metal"]:
		streak_h = _layer(4, 32, seed + 59, 2)
	var data := PackedByteArray()
	data.resize(SIZE * SIZE * 3)
	for y in SIZE:
		for x in SIZE:
			var i := y * SIZE + x
			var v := clampf(_shade(name, x, y, seed,
					coarse[i], mid[i], fine[i],
					streak_v[i] if not streak_v.is_empty() else 0.5,
					streak_h[i] if not streak_h.is_empty() else 0.5), 0.0, 1.0)
			var b := int(round(v * 255.0))
			data[i * 3] = b
			data[i * 3 + 1] = b
			data[i * 3 + 2] = b
	var img := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, data)
	img.generate_mipmaps()
	return img


## Normal map from the pattern's own height (its luminance), Sobel
## derivative with wrapped edges so the normal tiles with the albedo.
## Returns null for soft kinds, which deliberately have none.
static func normal_texture(kind: String) -> ImageTexture:
	var name := _canonical(kind)
	if not NORMAL_KINDS.has(name):
		return null
	if quality == "maximum" and not _maximum_ready(name):
		var saved := quality
		quality = "ultra"
		var stand_in := normal_texture(name)
		quality = saved
		return stand_in
	var key := name + "|" + quality
	if _normals.has(key):
		return _normals[key]
	var img := _take_async(key + "|normal")
	if img == null:
		img = _cached_image(name, quality, true)
	if img == null:
		img = _normal_image(texture(name).get_image(), quality)
		_store_image(name, quality, true, img)
	var tex := ImageTexture.create_from_image(img)
	_normals[key] = tex
	return tex


static func _normal_image(src_img: Image, q: String) -> Image:
	var size := src_img.get_width()
	var strength := NORMAL_STRENGTH_MAXIMUM if q == "maximum" \
			else NORMAL_STRENGTH_ULTRA if q == "ultra" \
			else NORMAL_STRENGTH_BEST if q == "best" else NORMAL_STRENGTH
	var src := src_img.get_data()
	var height := PackedFloat32Array()
	height.resize(size * size)
	for i in size * size:
		height[i] = float(src[i * 3]) / 255.0
	var data := PackedByteArray()
	data.resize(size * size * 3)
	for y in size:
		var ym := posmod(y - 1, size) * size
		var y0 := y * size
		var yp := posmod(y + 1, size) * size
		for x in size:
			var xm := posmod(x - 1, size)
			var xp := posmod(x + 1, size)
			var dx := (height[ym + xp] + 2.0 * height[y0 + xp] + height[yp + xp]
					- height[ym + xm] - 2.0 * height[y0 + xm] - height[yp + xm]) / 8.0
			var dy := (height[yp + xm] + 2.0 * height[yp + x] + height[yp + xp]
					- height[ym + xm] - 2.0 * height[ym + x] - height[ym + xp]) / 8.0
			# Image y runs down, tangent y runs up, hence the sign flip
			# on dy only. This is the OpenGL convention Godot expects.
			var nx := -dx * strength
			var ny := dy * strength
			var inv := 1.0 / sqrt(nx * nx + ny * ny + 1.0)
			var i := (y0 + x) * 3
			data[i] = int(round((nx * inv * 0.5 + 0.5) * 255.0))
			data[i + 1] = int(round((ny * inv * 0.5 + 0.5) * 255.0))
			data[i + 2] = int(round((inv * 0.5 + 0.5) * 255.0))
	var img := Image.create_from_data(size, size, false, Image.FORMAT_RGB8, data)
	img.generate_mipmaps()
	return img


## The best tier: the normal pattern at 256px, bilinearly refined so
## features keep their world scale, plus a micro-detail pass per
## kind. Building on the normal pixels (instead of a second pattern
## generator) is what guarantees best reads as the same material,
## only finer, and normal stays frozen.
static func _make_best_image(name: String) -> Image:
	# Base pixels straight from the generator: reading the texture
	# cache here would race worker threads and create ImageTextures
	# off the main thread.
	_async_mutex.lock()
	var base: PackedByteArray = _base_data.get(name, PackedByteArray())
	_async_mutex.unlock()
	if base.is_empty():
		base = _make_normal_image(name).get_data()
		_async_mutex.lock()
		_base_data[name] = base
		_async_mutex.unlock()
	var seed := _seed(name)
	var mid := _layer(16, 16, seed + 83, 2, SIZE_BEST)
	var streak_v := PackedFloat32Array()
	var streak_h := PackedFloat32Array()
	if name in ["fur", "bark", "grass", "thatch"]:
		streak_v = _layer(64, 8, seed + 97, 1, SIZE_BEST)
	if name in ["plank", "metal"]:
		streak_h = _layer(8, 64, seed + 103, 1, SIZE_BEST)
	# Speckle hash grid precomputed: one hash per 2x2 cell instead
	# of one per pixel, which was most of the generation cost.
	var speckle := PackedFloat32Array()
	speckle.resize(SIZE * SIZE)
	for sy in SIZE:
		for sx in SIZE:
			speckle[sy * SIZE + sx] = _hash2(sx, sy, seed + 113)
	# Bilinear taps into the 128 base, wrapped, precomputed per axis.
	var tap0 := PackedInt32Array()
	var tap1 := PackedInt32Array()
	var tap_t := PackedFloat32Array()
	tap0.resize(SIZE_BEST)
	tap1.resize(SIZE_BEST)
	tap_t.resize(SIZE_BEST)
	for i in SIZE_BEST:
		var f := (float(i) + 0.5) * 0.5 - 0.5
		var i0 := floori(f)
		tap0[i] = posmod(i0, SIZE)
		tap1[i] = posmod(i0 + 1, SIZE)
		tap_t[i] = f - float(i0)
	var data := PackedByteArray()
	data.resize(SIZE_BEST * SIZE_BEST * 3)
	for y in SIZE_BEST:
		var r0 := tap0[y] * SIZE
		var r1 := tap1[y] * SIZE
		var ty := tap_t[y]
		for x in SIZE_BEST:
			var i := y * SIZE_BEST + x
			var tx := tap_t[x]
			var a := float(base[(r0 + tap0[x]) * 3]) / 255.0
			var b := float(base[(r0 + tap1[x]) * 3]) / 255.0
			var c := float(base[(r1 + tap0[x]) * 3]) / 255.0
			var d := float(base[(r1 + tap1[x]) * 3]) / 255.0
			var v := lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)
			v += _detail_best(name, x, y, seed, v, mid[i],
					speckle[(y / 2) * SIZE + x / 2],
					streak_v[i] if not streak_v.is_empty() else 0.5,
					streak_h[i] if not streak_h.is_empty() else 0.5)
			var byte := int(round(clampf(v, 0.0, 1.0) * 255.0))
			data[i * 3] = byte
			data[i * 3 + 1] = byte
			data[i * 3 + 2] = byte
	var img := Image.create_from_data(SIZE_BEST, SIZE_BEST, false,
			Image.FORMAT_RGB8, data)
	img.generate_mipmaps()
	return img


## The ultra tier: the best pattern at 512px, bilinearly refined so
## features keep their world scale, plus a finer detail pass per
## kind. Same construction as best over normal, one rung up, which
## is what guarantees ultra reads as the same material, only finer,
## and both lower tiers stay frozen.
static func _make_ultra_image(name: String) -> Image:
	_async_mutex.lock()
	var base: PackedByteArray = _best_data.get(name, PackedByteArray())
	_async_mutex.unlock()
	if base.is_empty():
		base = _make_best_image(name).get_data()
		_async_mutex.lock()
		_best_data[name] = base
		_async_mutex.unlock()
	var seed := _seed(name)
	var fine := _layer(64, 64, seed + 151, 2, SIZE_ULTRA)
	var streak_v := PackedFloat32Array()
	var streak_h := PackedFloat32Array()
	if name in ["fur", "bark", "grass", "thatch"]:
		streak_v = _layer(128, 16, seed + 157, 1, SIZE_ULTRA)
	if name in ["plank", "metal"]:
		streak_h = _layer(16, 128, seed + 163, 1, SIZE_ULTRA)
	# Grain hash grid: one hash per 2x2 cell at 512 space, the same
	# world grain size best speckle had, resolved twice as fine.
	var grain := PackedFloat32Array()
	grain.resize(SIZE_BEST * SIZE_BEST)
	for gy in SIZE_BEST:
		for gx in SIZE_BEST:
			grain[gy * SIZE_BEST + gx] = _hash2(gx, gy, seed + 167)
	var tap0 := PackedInt32Array()
	var tap1 := PackedInt32Array()
	var tap_t := PackedFloat32Array()
	tap0.resize(SIZE_ULTRA)
	tap1.resize(SIZE_ULTRA)
	tap_t.resize(SIZE_ULTRA)
	for i in SIZE_ULTRA:
		var f := (float(i) + 0.5) * 0.5 - 0.5
		var i0 := floori(f)
		tap0[i] = posmod(i0, SIZE_BEST)
		tap1[i] = posmod(i0 + 1, SIZE_BEST)
		tap_t[i] = f - float(i0)
	var data := PackedByteArray()
	data.resize(SIZE_ULTRA * SIZE_ULTRA * 3)
	for y in SIZE_ULTRA:
		var r0 := tap0[y] * SIZE_BEST
		var r1 := tap1[y] * SIZE_BEST
		var ty := tap_t[y]
		for x in SIZE_ULTRA:
			var i := y * SIZE_ULTRA + x
			var tx := tap_t[x]
			var a := float(base[(r0 + tap0[x]) * 3]) / 255.0
			var b := float(base[(r0 + tap1[x]) * 3]) / 255.0
			var c := float(base[(r1 + tap0[x]) * 3]) / 255.0
			var d := float(base[(r1 + tap1[x]) * 3]) / 255.0
			var v := lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)
			v += _detail_ultra(name, x, y, seed, v, fine[i],
					grain[(y / 2) * SIZE_BEST + x / 2],
					streak_v[i] if not streak_v.is_empty() else 0.5,
					streak_h[i] if not streak_h.is_empty() else 0.5)
			var byte := int(round(clampf(v, 0.0, 1.0) * 255.0))
			data[i * 3] = byte
			data[i * 3 + 1] = byte
			data[i * 3 + 2] = byte
	var img := Image.create_from_data(SIZE_ULTRA, SIZE_ULTRA, false,
			Image.FORMAT_RGB8, data)
	img.generate_mipmaps()
	return img


## The maximum tier: the ultra pattern at 1024px, bilinearly
## refined so features keep their world scale, plus a finer detail
## pass per kind. Same construction as ultra over best, one rung
## up, which is what guarantees maximum reads as the same material,
## only finer, and every lower tier stays frozen.
static func _make_maximum_image(name: String) -> Image:
	_async_mutex.lock()
	var base: PackedByteArray = _ultra_data.get(name, PackedByteArray())
	_async_mutex.unlock()
	if base.is_empty():
		base = _make_ultra_image(name).get_data()
		_async_mutex.lock()
		_ultra_data[name] = base
		_async_mutex.unlock()
	var seed := _seed(name)
	var fine := _layer(128, 128, seed + 211, 2, SIZE_MAXIMUM)
	var streak_v := PackedFloat32Array()
	var streak_h := PackedFloat32Array()
	if name in ["fur", "bark", "grass", "thatch"]:
		streak_v = _layer(256, 32, seed + 217, 1, SIZE_MAXIMUM)
	if name in ["plank", "metal"]:
		streak_h = _layer(32, 256, seed + 223, 1, SIZE_MAXIMUM)
	# Grain hash grid: one hash per 2x2 cell at 1024 space, the
	# same world grain size ultra grain had, resolved twice as fine.
	var grain := PackedFloat32Array()
	grain.resize(SIZE_ULTRA * SIZE_ULTRA)
	for gy in SIZE_ULTRA:
		for gx in SIZE_ULTRA:
			grain[gy * SIZE_ULTRA + gx] = _hash2(gx, gy, seed + 227)
	var tap0 := PackedInt32Array()
	var tap1 := PackedInt32Array()
	var tap_t := PackedFloat32Array()
	tap0.resize(SIZE_MAXIMUM)
	tap1.resize(SIZE_MAXIMUM)
	tap_t.resize(SIZE_MAXIMUM)
	for i in SIZE_MAXIMUM:
		var f := (float(i) + 0.5) * 0.5 - 0.5
		var i0 := floori(f)
		tap0[i] = posmod(i0, SIZE_ULTRA)
		tap1[i] = posmod(i0 + 1, SIZE_ULTRA)
		tap_t[i] = f - float(i0)
	var data := PackedByteArray()
	data.resize(SIZE_MAXIMUM * SIZE_MAXIMUM * 3)
	for y in SIZE_MAXIMUM:
		var r0 := tap0[y] * SIZE_ULTRA
		var r1 := tap1[y] * SIZE_ULTRA
		var ty := tap_t[y]
		for x in SIZE_MAXIMUM:
			var i := y * SIZE_MAXIMUM + x
			var tx := tap_t[x]
			var a := float(base[(r0 + tap0[x]) * 3]) / 255.0
			var b := float(base[(r0 + tap1[x]) * 3]) / 255.0
			var c := float(base[(r1 + tap0[x]) * 3]) / 255.0
			var d := float(base[(r1 + tap1[x]) * 3]) / 255.0
			var v := lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)
			v += _detail_maximum(name, x, y, seed, v, fine[i],
					grain[(y / 2) * SIZE_ULTRA + x / 2],
					streak_v[i] if not streak_v.is_empty() else 0.5,
					streak_h[i] if not streak_h.is_empty() else 0.5)
			var byte := int(round(clampf(v, 0.0, 1.0) * 255.0))
			data[i * 3] = byte
			data[i * 3 + 1] = byte
			data[i * 3 + 2] = byte
	var img := Image.create_from_data(SIZE_MAXIMUM, SIZE_MAXIMUM, false,
			Image.FORMAT_RGB8, data)
	img.generate_mipmaps()
	return img


## Fine detail delta for one maximum pixel. Coordinates are 1024
## space, so pattern features are eight times the normal sizes
## (plank row 128, metal panel 512, scale cell 128). Every period
## divides 1024 or uses wrapped hash cells, so detail tiles.
static func _detail_maximum(kind: String, x: int, y: int, seed: int,
		base: float, fine: float, grain: float,
		streak_v: float, streak_h: float) -> float:
	var d := (grain - 0.5) * 0.028
	match kind:
		"brick", "block", "stone":
			if base < 0.68:
				if grain > 0.85:
					d += 0.04
				elif grain < 0.1:
					d -= 0.035
			else:
				# Pitting and hairline cracks on the face.
				if _hash2(x / 2, y / 2, seed + 229) > 0.988:
					d -= 0.08
				if _hash2(x / 64, y, seed + 233) > 0.996:
					d -= 0.06
				d += (fine - 0.5) * 0.03
		"cobble":
			if grain > 0.96:
				d -= 0.07
			d += (fine - 0.5) * 0.04
		"plank":
			var ly := y % 128
			d += 0.018 * sin(TAU * float(ly) / 3.0 + 5.0 * (fine - 0.5))
			d += (streak_h - 0.5) * 0.045
			# Nail slot across the lower-tier nail heads.
			var lx := x % 512
			for nx in [40.0, 472.0]:
				if absf(float(lx) - nx) < 4.0 and absf(float(ly) - 64.0) < 1.0:
					d -= 0.12
		"cloth":
			# Individual threads inside the ultra weave cells.
			var over := (x / 32 + y / 32) % 2 == 0
			d += 0.024 * sin(TAU * float(x % 4) / 4.0) if over \
					else 0.024 * sin(TAU * float(y % 4) / 4.0)
			if grain > 0.98:
				d += 0.045
		"fur":
			d += (streak_v - 0.5) * 0.075
			d += 0.022 * sin(TAU * float(x) / 3.0 + 7.0 * (fine - 0.5))
		"metal":
			d += (streak_h - 0.5) * 0.05
			if _hash2(x / 48, y, seed + 239) > 0.987:
				d -= 0.06
			if grain > 0.99:
				d += 0.06
		"grass":
			d += 0.055 * smoothstep(0.62, 0.92, streak_v)
			d -= 0.035 * (1.0 - smoothstep(0.08, 0.38, streak_v))
			if grain > 0.986:
				d += 0.08
		"sand":
			if _hash2(x, y, seed + 241) > 0.9965:
				d += 0.12
			d += (fine - 0.5) * 0.03
		"snow":
			if _hash2(x, y, seed + 251) > 0.9955:
				d += 0.06
			d += (fine - 0.5) * 0.022
		"dirt":
			if _hash2(x / 2, y / 2, seed + 257) > 0.972:
				d += 0.07
			elif grain < 0.03:
				d -= 0.055
		"bark":
			var local := x % 128
			var edge := minf(float(local), float(128 - local))
			d -= 0.09 * (1.0 - smoothstep(0.0, 8.0, edge))
			d += (streak_v - 0.5) * 0.065
			if grain > 0.98:
				d -= 0.055
		"leaf":
			# Secondary veins between the ultra vein lines.
			if base > 0.65 and absf(sin(TAU * float(x + y) / 24.0)) < 0.1:
				d += 0.03
			d += (fine - 0.5) * 0.03
		"thatch":
			d += (streak_v - 0.5) * 0.09
			d += 0.022 * sin(TAU * float(2 * x + y) / 6.0)
		"scale":
			var ly := y % 128
			if ly >= 104 and ly <= 112:
				d += 0.04
			elif ly < 8:
				d -= 0.045
			d += (fine - 0.5) * 0.026
		_:
			if grain > 0.97:
				d += 0.055
			elif grain < 0.03:
				d -= 0.055
			d += (fine - 0.5) * 0.03
	return d


## Fine detail delta for one ultra pixel. Coordinates are 512
## space, so pattern features are four times the normal sizes
## (plank row 64, metal panel 256, scale cell 64). Every period
## divides 512 or uses wrapped hash cells, so detail tiles.
static func _detail_ultra(kind: String, x: int, y: int, seed: int,
		base: float, fine: float, grain: float,
		streak_v: float, streak_h: float) -> float:
	var d := (grain - 0.5) * 0.035
	match kind:
		"brick", "block", "stone":
			if base < 0.68:
				if grain > 0.85:
					d += 0.05
				elif grain < 0.1:
					d -= 0.04
			else:
				# Pitting and hairline cracks on the face.
				if _hash2(x / 2, y / 2, seed + 173) > 0.985:
					d -= 0.09
				if _hash2(x / 32, y, seed + 179) > 0.995:
					d -= 0.07
				d += (fine - 0.5) * 0.035
		"cobble":
			if grain > 0.96:
				d -= 0.08
			d += (fine - 0.5) * 0.045
		"plank":
			var ly := y % 64
			d += 0.022 * sin(TAU * float(ly) / 3.0 + 5.0 * (fine - 0.5))
			d += (streak_h - 0.5) * 0.05
			# Nail slot across the best-tier nail heads.
			var lx := x % 256
			for nx in [20.0, 236.0]:
				if absf(float(lx) - nx) < 3.0 and absf(float(ly) - 32.0) < 1.0:
					d -= 0.12
		"cloth":
			# Individual threads inside the best weave cells.
			var over := (x / 16 + y / 16) % 2 == 0
			d += 0.028 * sin(TAU * float(x % 4) / 4.0) if over \
					else 0.028 * sin(TAU * float(y % 4) / 4.0)
			if grain > 0.98:
				d += 0.05
		"fur":
			d += (streak_v - 0.5) * 0.085
			d += 0.025 * sin(TAU * float(x) / 3.0 + 7.0 * (fine - 0.5))
		"metal":
			d += (streak_h - 0.5) * 0.055
			if _hash2(x / 24, y, seed + 181) > 0.985:
				d -= 0.07
			if grain > 0.99:
				d += 0.07
		"grass":
			d += 0.06 * smoothstep(0.62, 0.92, streak_v)
			d -= 0.04 * (1.0 - smoothstep(0.08, 0.38, streak_v))
			if grain > 0.985:
				d += 0.09
		"sand":
			if _hash2(x, y, seed + 191) > 0.996:
				d += 0.13
			d += (fine - 0.5) * 0.035
		"snow":
			if _hash2(x, y, seed + 193) > 0.995:
				d += 0.07
			d += (fine - 0.5) * 0.025
		"dirt":
			if _hash2(x / 2, y / 2, seed + 197) > 0.97:
				d += 0.08
			elif grain < 0.03:
				d -= 0.06
		"bark":
			var local := x % 64
			var edge := minf(float(local), float(64 - local))
			d -= 0.10 * (1.0 - smoothstep(0.0, 6.0, edge))
			d += (streak_v - 0.5) * 0.07
			if grain > 0.98:
				d -= 0.06
		"leaf":
			# Secondary veins between the best-tier vein lines.
			if base > 0.65 and absf(sin(TAU * float(x + y) / 16.0)) < 0.1:
				d += 0.035
			d += (fine - 0.5) * 0.035
		"thatch":
			d += (streak_v - 0.5) * 0.10
			d += 0.025 * sin(TAU * float(2 * x + y) / 6.0)
		"scale":
			var ly := y % 64
			if ly >= 52 and ly <= 56:
				d += 0.045
			elif ly < 6:
				d -= 0.05
			d += (fine - 0.5) * 0.03
		_:
			if grain > 0.97:
				d += 0.06
			elif grain < 0.03:
				d -= 0.06
			d += (fine - 0.5) * 0.035
	return d


## Micro-detail delta for one best-tier pixel. Coordinates are 256
## space, so pattern features are double the normal sizes (plank row
## 32, metal panel 128, scale cell 32). Every period divides 256 or
## uses wrapped hash cells, so the detail tiles with the base.
static func _detail_best(kind: String, x: int, y: int, seed: int,
		base: float, mid: float, speckle: float,
		streak_v: float, streak_h: float) -> float:
	var d := (speckle - 0.5) * 0.05
	match kind:
		"brick", "block", "stone":
			if base < 0.68:
				# Mortar: sand speckle in the joints.
				if speckle > 0.8:
					d += 0.06
				elif speckle < 0.15:
					d -= 0.05
			else:
				# Face chips, a few per unit.
				if _hash2(x / 3, y / 3, seed + 127) > 0.965:
					d -= 0.10
				if kind == "stone":
					d += 0.02 * sin(TAU * float(x + 2 * y) / 16.0)
				if kind == "block":
					d += (mid - 0.5) * 0.04
		"cobble":
			if speckle > 0.94:
				d -= 0.09
			d += (mid - 0.5) * 0.05
		"plank":
			var ly := y % 32
			d += 0.03 * sin(TAU * float(ly) / 4.0 + 4.0 * (mid - 0.5))
			d += (streak_h - 0.5) * 0.06
			# Nail heads near each plank end.
			var lx := x % 128
			for nx in [10.0, 118.0]:
				var ndx: float = float(lx) - nx
				var ndy := float(ly) - 16.0
				var nd := sqrt(ndx * ndx + ndy * ndy)
				if nd < 2.5:
					d -= 0.25
				elif nd < 4.0:
					d += 0.06
		"cloth":
			var over := (x / 8 + y / 8) % 2 == 0
			d += 0.035 * sin(TAU * float(x % 8) / 8.0) if over \
					else 0.035 * sin(TAU * float(y % 8) / 8.0)
		"fur":
			d += (streak_v - 0.5) * 0.10
			d += 0.03 * sin(TAU * float(x) / 4.0 + 6.0 * (mid - 0.5))
		"metal":
			d += (streak_h - 0.5) * 0.07
			# Scratches: short horizontal runs, hash-gated per row.
			if _hash2(x / 16, y, seed + 131) > 0.97:
				d -= 0.08
			if speckle > 0.98:
				d += 0.06
		"grass":
			d += 0.07 * smoothstep(0.6, 0.9, streak_v)
			d -= 0.05 * (1.0 - smoothstep(0.1, 0.4, streak_v))
			if speckle > 0.97:
				d += 0.08
		"sand":
			if _hash2(x, y, seed + 137) > 0.992:
				d += 0.12
			d += (mid - 0.5) * 0.04
		"snow":
			if _hash2(x, y, seed + 139) > 0.99:
				d += 0.06
			d += (mid - 0.5) * 0.03
		"dirt":
			if _hash2(x / 3, y / 3, seed + 149) > 0.95:
				d += 0.09
			elif speckle < 0.04:
				d -= 0.07
		"bark":
			var local := x % 32
			var edge := minf(float(local), float(32 - local))
			d -= 0.12 * (1.0 - smoothstep(0.0, 4.0, edge))
			d += (streak_v - 0.5) * 0.08
		"leaf":
			if base > 0.65 and absf(sin(TAU * float(x + y) / 16.0)) < 0.12:
				d += 0.04
			d += (mid - 0.5) * 0.04
		"thatch":
			d += (streak_v - 0.5) * 0.12
			d += 0.03 * sin(TAU * float(2 * x + y) / 8.0)
		"scale":
			var ly := y % 32
			if ly >= 26 and ly <= 28:
				d += 0.05
			elif ly < 4:
				d -= 0.06
		_:
			# ground
			if speckle > 0.96:
				d += 0.07
			elif speckle < 0.04:
				d -= 0.07
			d += (mid - 0.5) * 0.04
	return d


static func _canonical(kind: String) -> String:
	return kind if KINDS.has(kind) else "ground"


## Own string hash, not String.hash(), so the seed is pinned to this
## file and cannot drift with engine internals.
static func _seed(kind: String) -> int:
	var h := 2166136261
	for i in kind.length():
		h = ((h ^ kind.unicode_at(i)) * 16777619) & 0xFFFFFFFF
	return int(h % 1000003) + 1


## Integer lattice hash to 0..1. Inputs are small (wrapped cell ids),
## and every multiply is masked back to 32 bits, so the result is
## identical on every platform and run.
static func _hash2(ix: int, iy: int, seed: int) -> float:
	var h := (ix * 374761393 + iy * 668265263 + seed * 362437) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777215.0


## One tileable value-noise layer over the whole image. Lattice
## indices wrap modulo the cell count, which is what makes the layer
## seamless; each octave doubles the cells. Stretched cell counts
## (32x4, 4x32) give the directional streaks fur, bark and brushed
## metal need.
static func _layer(cells_x: int, cells_y: int, seed: int, octaves: int, size: int = SIZE) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(size * size)
	var amp := 0.5
	var total := 0.0
	for o in octaves:
		var cx := cells_x * (1 << o)
		var cy := cells_y * (1 << o)
		var lattice := PackedFloat32Array()
		lattice.resize(cx * cy)
		for j in cy:
			for i in cx:
				lattice[j * cx + i] = _hash2(i, j, seed + o * 131)
		var x0 := PackedInt32Array()
		var x1 := PackedInt32Array()
		var ux := PackedFloat32Array()
		x0.resize(size)
		x1.resize(size)
		ux.resize(size)
		for x in size:
			var fx := float(x) * float(cx) / float(size)
			var ix := floori(fx)
			var tx := fx - float(ix)
			x0[x] = ix % cx
			x1[x] = (ix + 1) % cx
			ux[x] = tx * tx * (3.0 - 2.0 * tx)
		var y0 := PackedInt32Array()
		var y1 := PackedInt32Array()
		var uy := PackedFloat32Array()
		y0.resize(size)
		y1.resize(size)
		uy.resize(size)
		for y in size:
			var fy := float(y) * float(cy) / float(size)
			var iy := floori(fy)
			var ty := fy - float(iy)
			y0[y] = iy % cy
			y1[y] = (iy + 1) % cy
			uy[y] = ty * ty * (3.0 - 2.0 * ty)
		for y in size:
			var r0 := y0[y] * cx
			var r1 := y1[y] * cx
			var base := y * size
			for x in size:
				var a := lattice[r0 + x0[x]]
				var top := a + (lattice[r0 + x1[x]] - a) * ux[x]
				var b := lattice[r1 + x0[x]]
				var bot := b + (lattice[r1 + x1[x]] - b) * ux[x]
				out[base + x] += amp * (top + (bot - top) * uy[y])
		total += amp
		amp *= 0.5
	for i in out.size():
		out[i] /= total
	return out


## Shade for one pixel, 0..1 before clamping. Noise scalars are the
## layer values at this pixel. All geometry uses modulo coordinates
## with periods dividing SIZE, so every pattern tiles.
static func _shade(kind: String, x: int, y: int, seed: int,
		coarse: float, mid: float, fine: float,
		streak_v: float, streak_h: float) -> float:
	match kind:
		"brick":
			return _courses(x, y, seed, 16, 32, 2, mid, fine)
		"block":
			return _courses(x, y, seed, 32, 32, 3, mid, fine)
		"stone":
			return _stone(x, y, seed, coarse, fine)
		"cobble":
			var b := _blob(x, y, seed, 32, 14.0, 12.0)
			var face := 0.90 - 0.22 * b.x * b.x + (b.y - 0.5) * 0.10 + (mid - 0.5) * 0.08
			var joint := 0.50 + (fine - 0.5) * 0.08
			return lerpf(joint, face, 1.0 - smoothstep(0.90, 1.04, b.x))
		"leaf":
			var b := _blob(x, y, seed, 32, 11.0, 15.0)
			var face := 0.86 - 0.18 * b.x * b.x + (b.y - 0.5) * 0.12 + (mid - 0.5) * 0.06
			if absf(b.z) < 1.2 and b.x < 0.95:
				face += 0.07 * (1.0 - absf(b.z) / 1.2)
			var shadow := 0.58 + (fine - 0.5) * 0.06
			return lerpf(shadow, face, 1.0 - smoothstep(0.92, 1.05, b.x))
		"plank":
			var plank := y / 16
			var ly := y % 16
			if ly < 2:
				return 0.52 + (fine - 0.5) * 0.06
			var shade := 0.88 + (_hash2(plank, 3, seed) - 0.5) * 0.10
			shade += 0.045 * sin(TAU * float(ly) / 4.5 + 3.0 * (coarse - 0.5) + float(plank) * 1.7)
			shade += (streak_h - 0.5) * 0.09 + (fine - 0.5) * 0.04
			var jx := _hash2(plank, 9, seed) * float(SIZE)
			var jdx := absf(float(x) - jx)
			jdx = minf(jdx, float(SIZE) - jdx)
			if jdx < 1.5:
				shade -= 0.22 * (1.0 - jdx / 1.5)
			if _hash2(plank, 21, seed) < 0.45:
				var kx := _hash2(plank, 33, seed) * float(SIZE)
				var kdx := absf(float(x) - kx)
				kdx = minf(kdx, float(SIZE) - kdx)
				var kdy := float(ly) - 8.0
				var kd := sqrt(kdx * kdx * 0.6 + kdy * kdy)
				if kd < 6.0:
					shade -= 0.16 * (1.0 - kd / 6.0) * (0.6 + 0.4 * sin(kd * 2.2))
			if ly == 2:
				shade -= 0.04
			if ly == 15:
				shade += 0.03
			return shade
		"cloth":
			var over := (x / 4 + y / 4) % 2 == 0
			var profile := sin(PI * (float(x % 4) + 0.5) / 4.0) if over \
					else sin(PI * (float(y % 4) + 0.5) / 4.0)
			return 0.82 + 0.13 * profile + (fine - 0.5) * 0.04
		"fur":
			return 0.79 + 0.15 * streak_v \
					+ 0.05 * sin(TAU * float(x) / 8.0 + 4.0 * (mid - 0.5)) \
					+ 0.03 * sin(TAU * float(y) / 64.0) + (fine - 0.5) * 0.04
		"metal":
			var lx := x % 64
			var ly := y % 64
			if lx < 3 or ly < 3:
				return 0.58 + (fine - 0.5) * 0.04
			var shade := 0.89 + (_hash2(x / 64, y / 64, seed) - 0.5) * 0.05
			shade += (streak_h - 0.5) * 0.10 + (fine - 0.5) * 0.03
			if lx == 3 or ly == 3:
				shade += 0.05
			if lx == 63 or ly == 63:
				shade -= 0.05
			var rx := 9.0 if lx < 32 else 54.0
			var ry := 9.0 if ly < 32 else 54.0
			var rdx := float(lx) - rx
			var rdy := float(ly) - ry
			var rd := sqrt(rdx * rdx + rdy * rdy)
			if rd < 2.0:
				shade += 0.08
			elif rd < 3.5:
				shade -= 0.12
			return shade
		"grass":
			# Blade streaks stay faint: at world scale strong streaks
			# read as brushed stripes, not grass (render check
			# 2026-12-13). Patchiness carries the pattern instead.
			var shade := 0.78 + (coarse - 0.5) * 0.09 + (mid - 0.5) * 0.08 \
					+ (fine - 0.5) * 0.06
			shade += 0.06 * smoothstep(0.55, 0.85, streak_v)
			shade -= 0.04 * (1.0 - smoothstep(0.15, 0.45, streak_v))
			var speckle := _hash2(x / 2, y / 2, seed + 5)
			if speckle > 0.92:
				shade += 0.07
			elif speckle < 0.06:
				shade -= 0.06
			return shade
		"sand":
			# Ripples faint and heavily warped: regular bands at
			# world scale read as wallpaper (render check 2026-12-13).
			var ripple := sin(TAU * (float(y)
					+ 9.0 * sin(TAU * float(x) / float(SIZE))
					+ 26.0 * (coarse - 0.5) + 10.0 * (mid - 0.5)) / 16.0)
			return 0.86 + 0.014 * ripple \
					+ (coarse - 0.5) * 0.07 + (fine - 0.5) * 0.06 \
					+ (mid - 0.5) * 0.04
		"snow":
			var shade := 0.94 + (coarse - 0.5) * 0.07 + (mid - 0.5) * 0.03
			var speckle := _hash2(x / 2, y / 2, seed + 5)
			if speckle > 0.985:
				shade = 1.0
			elif speckle < 0.04:
				shade -= 0.05
			return shade
		"dirt":
			var shade := 0.80 + (mid - 0.5) * 0.20 + (coarse - 0.5) * 0.10 \
					+ (fine - 0.5) * 0.07
			shade -= 0.08 * (1.0 - smoothstep(0.2, 0.45, mid))
			var speckle := _hash2(x / 2, y / 2, seed + 5)
			if speckle > 0.93:
				shade += 0.08
			elif speckle < 0.05:
				shade -= 0.07
			return shade
		"bark":
			# Column boundary wobbles with coarse noise. The wobble is
			# periodic, so the fissures still line up across the seam.
			var wx := float(x) + (coarse - 0.5) * 12.0
			var col := floori(wx / 16.0)
			var local := fposmod(wx, 16.0)
			var edge := minf(local, 16.0 - local)
			var shade := 0.84 + (_hash2(posmod(col, 8), 2, seed) - 0.5) * 0.12
			shade += (streak_v - 0.5) * 0.14 + (fine - 0.5) * 0.05
			shade -= 0.26 * (1.0 - smoothstep(0.0, 3.5, edge))
			shade -= 0.10 * smoothstep(0.74, 0.88, mid)
			return shade
		"thatch":
			var row := y / 16
			var ly := y % 16
			var shade := 0.84 + (_hash2(row, 4, seed) - 0.5) * 0.08
			shade += (streak_v - 0.5) * 0.16
			shade += 0.05 * sin(TAU * float(2 * x + y) / 8.0)
			shade += (fine - 0.5) * 0.05
			if ly < 4:
				shade -= 0.16 * (1.0 - float(ly) / 4.0)
			if ly >= 14:
				shade += 0.04
			return shade
		"scale":
			var row := y / 16
			var ly := y % 16
			var sx := (x + (8 if row % 2 == 1 else 0)) % SIZE
			var dx := float(sx % 16) - 7.5
			var dy := float(ly) - 3.0
			var d := sqrt(dx * dx + dy * dy * 1.21) / 10.0
			var shade := 0.90 + (_hash2(sx / 16, row, seed) - 0.5) * 0.10
			shade += (fine - 0.5) * 0.04
			shade -= 0.14 * smoothstep(0.65, 1.0, d)
			shade += 0.05 * (1.0 - smoothstep(0.0, 0.5, d))
			shade -= 0.18 * (1.0 - smoothstep(0.0, 0.12, absf(d - 0.98)))
			if ly < 3:
				shade -= 0.14 * (1.0 - float(ly) / 3.0)
			return shade
	# ground, and the fallback every unknown kind lands on
	var shade := 0.84 + (coarse - 0.5) * 0.18 + (mid - 0.5) * 0.08 \
			+ (fine - 0.5) * 0.06
	shade -= 0.10 * smoothstep(0.72, 0.9, fine)
	return shade


## Brick and block courses: offset rows, mortar joints, per-unit
## tone, a shadow line inside the top and left edges so units read
## as raised even before the normal map.
static func _courses(x: int, y: int, seed: int, h: int, w: int,
		mortar: int, mid: float, fine: float) -> float:
	var row := y / h
	var ly := y % h
	var sx := (x + (w / 2 if row % 2 == 1 else 0)) % SIZE
	var lx := sx % w
	if ly < mortar or lx < mortar:
		return 0.58 + (fine - 0.5) * 0.07
	var face := 0.88 + (_hash2(sx / w, row, seed) - 0.5) * 0.12
	face += (mid - 0.5) * 0.07 + (fine - 0.5) * 0.05
	if ly == mortar or lx == mortar:
		face -= 0.05
	if ly == h - 1 or lx == w - 1:
		face += 0.03
	return face


## Irregular ashlar: each course splits into uneven widths from a
## fixed template (every row sums to SIZE, so it tiles), shifted per
## row so joints never line up into a grid.
static func _stone(x: int, y: int, seed: int, coarse: float, fine: float) -> float:
	const ROWS := [[44, 32, 52], [30, 58, 40], [56, 28, 44], [38, 38, 52]]
	var row := y / 32
	var ly := y % 32
	var sx := (x + row * 41) % SIZE
	var seg := 0
	var start := 0
	for w in ROWS[row]:
		if sx < start + w:
			break
		start += w
		seg += 1
	var local := sx - start
	var seg_w: int = ROWS[row][seg]
	var jx := 1.0 - smoothstep(1.5, 4.0, minf(float(local), float(seg_w - local)))
	var jy := 1.0 - smoothstep(1.5, 4.0, minf(float(ly), float(32 - ly)))
	var face := 0.87 + (_hash2(seg, row, seed) - 0.5) * 0.12
	face += (coarse - 0.5) * 0.10 + (fine - 0.5) * 0.05
	var mortar := 0.58 + (fine - 0.5) * 0.06
	return lerpf(face, mortar, maxf(jx, jy))


## Nearest jittered ellipse in a wrapped grid, for cobbles and
## leaves. Neighbouring cells are searched with wrapped ids, so a
## stone crossing the image edge continues on the other side.
## Returns (normalized distance, per-blob tone, dx, dy).
static func _blob(x: int, y: int, seed: int, cell: int,
		rx_base: float, ry_base: float) -> Vector4:
	var cols := SIZE / cell
	var col := x / cell
	var row := y / cell
	var best := Vector4(99.0, 0.5, 0.0, 0.0)
	for dr in range(-1, 2):
		for dc in range(-1, 2):
			var cu := col + dc
			var ru := row + dr
			# Skip cells too far away to reach the blend range; their
			# exact distance cannot change the shade, only cost time.
			var cx0 := float(cu * cell) + float(cell) * 0.5 \
					+ (float(cell) * 0.5 if posmod(ru, cols) % 2 == 1 else 0.0)
			var cy0 := float(ru * cell) + float(cell) * 0.5
			if absf(float(x) + 0.5 - cx0) > rx_base * 1.21 + float(cell) * 0.125 \
					or absf(float(y) + 0.5 - cy0) > ry_base * 1.21 + float(cell) * 0.125:
				continue
			var ci := posmod(cu, cols)
			var ri := posmod(ru, cols)
			var hv := _hash2(ci, ri, seed)
			var hv2: float = fposmod(hv * 7.13, 1.0)
			var hv3: float = fposmod(hv * 13.71, 1.0)
			var cx := float(cu * cell) + float(cell) * 0.5 \
					+ (float(cell) * 0.5 if ri % 2 == 1 else 0.0) \
					+ (hv - 0.5) * float(cell) * 0.25
			var cy := float(ru * cell) + float(cell) * 0.5 \
					+ (hv2 - 0.5) * float(cell) * 0.25
			var dx := float(x) + 0.5 - cx
			var dy := float(y) + 0.5 - cy
			var rx := rx_base * (0.85 + 0.3 * hv3)
			var ry := ry_base * (0.85 + 0.3 * hv)
			var ex := dx / rx
			var ey := dy / ry
			var d := sqrt(ex * ex + ey * ey)
			if d < best.x:
				best = Vector4(d, hv3, dx, dy)
	return best
