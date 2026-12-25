class_name SaveCleanToolkit
extends RefCounted
## Save tamper cleaning: one seam for untrusted save
## data. JSON can hand back any type in any field,
## and int() on a dict or array is a script error,
## not a fallback, so every save container routes
## through here on load. Data in, bounded correctly
## typed data out: wrong types fall back, counts
## clamp, bloat caps, nested junk drops.
## Install: one preload line.

const MAX_COUNT := 999999
const MAX_KEYS := 64
const MAX_KEY_LEN := 64
const MAX_TEXT_LEN := 512


## Numeric save field or fallback: JSON numbers
## only, never NaN/inf, never int(dict) errors.
static func integer(value: Variant,
		fallback: int = 0) -> int:
	if typeof(value) in [TYPE_INT, TYPE_FLOAT] \
			and is_finite(float(value)):
		return int(clampf(float(value), -9.0e15, 9.0e15))
	return fallback


static func clamped_int(value: Variant, lo: int,
		hi: int, fallback: int = 0) -> int:
	return clampi(integer(value, fallback), lo, hi)


static func number(value: Variant,
		fallback: float = 0.0) -> float:
	if typeof(value) in [TYPE_INT, TYPE_FLOAT] \
			and is_finite(float(value)):
		return clampf(float(value), -9.0e15, 9.0e15)
	return fallback


## Short clean string: only real strings survive,
## capped. str(dict) would launder junk into a
## plausible id.
static func text(value: Variant,
		cap: int = MAX_TEXT_LEN) -> String:
	if typeof(value) != TYPE_STRING:
		return ""
	return str(value).left(maxi(0, cap))


## id -> count stock map. Keys are short strings,
## values positive clamped counts; zero, negative,
## and wrong-typed rows drop. allowed, when
## non-empty, is the known-id list.
static func count_map(raw: Variant, allowed: Array = [],
		cap: int = MAX_COUNT) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for key in raw:
		if out.size() >= MAX_KEYS:
			break
		var id := text(key, MAX_KEY_LEN)
		if id == "" or (not allowed.is_empty() \
				and id not in allowed):
			continue
		var n := clamped_int(raw[key], 0, cap)
		if n > 0:
			out[id] = n
	return out


## id -> int map where zero is a real value
## (timestamps, tiers, days). Values clamp [lo, hi].
static func int_map(raw: Variant, lo: int, hi: int,
		allowed: Array = []) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for key in raw:
		if out.size() >= MAX_KEYS:
			break
		var id := text(key, MAX_KEY_LEN)
		if id == "" or typeof(raw[key]) not in \
				[TYPE_INT, TYPE_FLOAT] \
				or (not allowed.is_empty() \
				and id not in allowed):
			continue
		out[id] = clamped_int(raw[key], lo, hi, lo)
	return out


## Deduped short-string list, capped. allowed, when
## non-empty, is the known-id list.
static func string_list(raw: Variant,
		allowed: Array = [], cap: int = 64) -> Array:
	var out: Array = []
	if not raw is Array:
		return out
	for value in raw:
		if out.size() >= cap:
			break
		var id := text(value, MAX_KEY_LEN)
		if id == "" or id in out \
				or (not allowed.is_empty() \
				and id not in allowed):
			continue
		out.append(id)
	return out


## Shallow scalar dict: string keys, bool, finite
## number, or capped-string values only. Nested
## containers drop, so a tampered record can neither
## crash a typed reader nor bloat the next save.
static func scalar_dict(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for key in raw:
		if out.size() >= MAX_KEYS:
			break
		var id := text(key, MAX_KEY_LEN)
		if id == "":
			continue
		var value: Variant = raw[key]
		match typeof(value):
			TYPE_BOOL:
				out[id] = bool(value)
			TYPE_INT, TYPE_FLOAT:
				if is_finite(float(value)):
					out[id] = clampf(float(value),
						-9.0e15, 9.0e15) \
						if typeof(value) == TYPE_FLOAT \
						else value
			TYPE_STRING:
				out[id] = text(value)
	return out


## List of scalar records: non-dict rows drop, each
## row scalar-cleaned, list capped. For quest-log
## and similar row saves; the caller
## validates which fields a row must carry.
static func records(raw: Variant,
		cap: int = 64) -> Array:
	var out: Array = []
	if not raw is Array:
		return out
	for row in raw:
		if out.size() >= maxi(0, cap):
			break
		if row is Dictionary:
			out.append(scalar_dict(row))
	return out


## Bool-only field read: a real bool or the fallback.
## 1 and "true" are junk in a bool field, not truth.
static func bool_field(row: Variant, key: String,
		fallback: bool = false) -> bool:
	if row is Dictionary and typeof(row.get(key)) == TYPE_BOOL:
		return bool(row[key])
	return fallback


## Unix timestamp that never sits in the future: a
## clock-forward save would freeze any elapsed-time
## clock until that date arrives. Future stamps clamp
## to the caller's now; junk and negative stamps are 0.
static func timestamp_not_future(value: Variant,
		now_unix: int) -> int:
	return clampi(integer(value, 0), 0, maxi(0, now_unix))


## The one nested record a scalar row may carry,
## scalar-cleaned. Kept only when required_field (when
## named) is real non-empty text: a nested dict a
## reader dot-accesses must never arrive empty.
static func nested_scalar(row: Variant, key: String,
		required_field: String = "") -> Dictionary:
	if not row is Dictionary or not row.get(key) is Dictionary:
		return {}
	var out := scalar_dict(row[key])
	if required_field != "" \
			and text(out.get(required_field, ""),
				MAX_KEY_LEN) == "":
		return {}
	return out


## Positional record list: position is identity, so a
## non-dict row becomes a cleaned copy of placeholder
## in place instead of dropping and shifting every
## later row. Dict rows scalar-clean; list capped.
## Each placeholder copy is independent.
static func slot_records(raw: Variant, cap: int = 64,
		placeholder: Dictionary = {}) -> Array:
	var out: Array = []
	if not raw is Array:
		return out
	var clean_placeholder := scalar_dict(placeholder)
	for row in raw:
		if out.size() >= maxi(0, cap):
			break
		if row is Dictionary:
			out.append(scalar_dict(row))
		else:
			out.append(clean_placeholder.duplicate())
	return out
## Copy of row with the named fields integer-clamped.
## Only fields present are touched (absent stays absent,
## so defaults remain the caller's); junk field names
## and non-dict rows are inert. A huge float in a known
## field would overflow a raw int() reader downstream;
## this is the clamp that reader assumes happened.
static func clamp_int_fields(row: Variant,
		fields: Array, lo: int, hi: int,
		fallback: int = 0) -> Dictionary:
	if not row is Dictionary:
		return {}
	var out: Dictionary = row.duplicate()
	for field in fields:
		var key := text(field, MAX_KEY_LEN)
		if key != "" and out.has(key):
			out[key] = clamped_int(out[key], lo, hi,
				fallback)
	return out


## Copy of row with the named fields number-clamped
## to [lo, hi]; junk values take fallback first.
static func clamp_number_fields(row: Variant,
		fields: Array, lo: float, hi: float,
		fallback: float = 0.0) -> Dictionary:
	if not row is Dictionary:
		return {}
	var out: Dictionary = row.duplicate()
	for field in fields:
		var key := text(field, MAX_KEY_LEN)
		if key != "" and out.has(key):
			out[key] = clampf(number(out[key], fallback),
				lo, hi)
	return out


## Copy of row with the named timestamp fields clamped
## to never sit after now_unix (see
## timestamp_not_future); absent fields stay absent.
static func clamp_timestamp_fields(row: Variant,
		fields: Array, now_unix: int) -> Dictionary:
	if not row is Dictionary:
		return {}
	var out: Dictionary = row.duplicate()
	for field in fields:
		var key := text(field, MAX_KEY_LEN)
		if key != "" and out.has(key):
			out[key] = timestamp_not_future(out[key],
				now_unix)
	return out


## Signed id/amount rows: kind and id are required
## capped text, amount clamps to [-cap_amount,
## cap_amount] keeping its sign (a negative amount is
## a signed adjustment; zeroing it would silently
## forgive the removal). Junk rows drop, list capped.
static func id_amount_rows(raw: Variant,
		cap: int = 8,
		cap_amount: int = MAX_COUNT) -> Array:
	var out: Array = []
	if not raw is Array:
		return out
	var limit := maxi(0, cap_amount)
	for row in raw:
		if out.size() >= maxi(0, cap):
			break
		if not row is Dictionary:
			continue
		var kind := text(row.get("kind", ""), 32)
		var id := text(row.get("id", ""), MAX_KEY_LEN)
		if kind == "" or id == "":
			continue
		out.append({"kind": kind, "id": id,
			"amount": clamped_int(row.get("amount", 0),
				-limit, limit, 0)})
	return out
