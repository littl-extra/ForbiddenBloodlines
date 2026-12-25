extends RefCounted
## JSON write via temp file then rename, so a crash mid-write
## leaves the old file or the new one, not a torn one, as far as
## the rename is atomic. The temp file is flushed before the
## rename and removed when the rename fails, so a failed write
## never leaves a stray .tmp behind or reports success for
## bytes that never reached the file. Missing parent
## directories are created. Safe parse returns {} on any
## failure.
##
## Junk data is refused, never silently mangled: NAN/INF,
## objects, engine value types (Vector2, Color, ...),
## non-string keys, and cyclic or absurdly deep structures
## make write() return false with the old file untouched,
## instead of stringifying to null, 1e99999, an instance-id
## string, or "{...}" and reporting success. Packed numeric
## and string arrays are JSON-safe and round-trip as arrays.
## read() likewise replaces any non-finite float a hand-edited
## file smuggled in (1e99999) with null, so a poisoned file
## cannot hand INF to its consumers.
##
## Leaf addon, zero dependencies. This lived in addons/save/;
## it moved here so save, procgen, input, localization and
## services can all persist through it without coupling to the
## whole save folder (and without the save<->procgen cycle:
## save/quality preloads procgen/platform, procgen/composer
## only ever wanted this file). The old
## res://addons/save/atomic_json.gd is a compatibility shim
## extending this file; new code preloads
## res://addons/atomic_json/atomic_json.gd directly.

const MAX_DEPTH := 64
const MAX_INDENT := 16

## True only for values JSON can represent without loss or
## invention. Depth caps cycles: a self-referential structure
## walks down to the cap and is refused, never recursed forever.
static func _json_safe(value: Variant, depth: int) -> bool:
	if depth > MAX_DEPTH:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return true
		TYPE_FLOAT:
			return is_finite(value)
		TYPE_ARRAY:
			for item in value:
				if not _json_safe(item, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			for key in value:
				if typeof(key) != TYPE_STRING:
					return false
				if not _json_safe(value[key], depth + 1):
					return false
			return true
		TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_INT32_ARRAY, \
				TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_STRING_ARRAY:
			return true
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			for item in value:
				if not is_finite(item):
					return false
			return true
	return false

## Non-finite floats from a hand-edited file read as null,
## the same value JSON itself gives an unrepresentable number.
static func _clean(value: Variant, depth: int) -> Variant:
	if depth > MAX_DEPTH:
		return null
	if typeof(value) == TYPE_FLOAT and not is_finite(value):
		return null
	if value is Array:
		var out: Array = []
		for item in value:
			out.append(_clean(item, depth + 1))
		return out
	if value is Dictionary:
		var out: Dictionary = {}
		for key in value:
			out[key] = _clean(value[key], depth + 1)
		return out
	return value

static func write(path: String, data: Dictionary, indent := "") -> bool:
	if path.strip_edges() == "" or path.ends_with("/"):
		return false
	if not _json_safe(data, 0):
		return false
	var base := path.get_base_dir()
	if base != "" and not DirAccess.dir_exists_absolute(base):
		if DirAccess.make_dir_recursive_absolute(base) != OK:
			return false
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	if not file.store_string(JSON.stringify(data,
			indent.substr(0, MAX_INDENT))):
		file.close()
		DirAccess.remove_absolute(tmp)
		return false
	file.flush()
	file.close()
	if DirAccess.rename_absolute(tmp, path) != OK:
		DirAccess.remove_absolute(tmp)
		return false
	return true

static func read(path: String) -> Dictionary:
	if path.strip_edges() == "" or not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	if not text.strip_edges().begins_with("{"):
		return {}
	var parsed: Variant = JSON.parse_string(text)
	return _clean(parsed, 0) if parsed is Dictionary else {}
