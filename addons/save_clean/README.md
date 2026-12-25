# save_clean

One seam for untrusted save data. JSON can hand back any
type in any field, and `int()` on a dict or array is a
script error, not a fallback, so every save container
routes through here on load.

- `integer` / `clamped_int` / `number`: JSON numbers
  only, finite, clamped; anything else is the fallback.
- `text`: real strings only, capped. `str(dict)` never
  launders junk into a plausible id.
- `count_map`: id -> positive clamped count; zero,
  negative, wrong-typed and unknown rows drop.
- `int_map`: id -> clamped int where zero is real
  (timestamps, tiers, days).
- `string_list`: deduped short strings, capped,
  optional known-id list.
- `scalar_dict`: shallow bool/number/capped-string
  record; nested containers drop.
- `records`: list of scalar-cleaned row dicts, capped;
  non-dict rows drop.
- `slot_records`: positional records; a non-dict row
  becomes a cleaned placeholder copy in place, so
  positions (slot identity) never shift.
- `nested_scalar`: the one nested record a row may
  carry, scalar-cleaned, kept only when its required
  text field is real; empty nested dicts drop whole.
- `timestamp_not_future`: future unix stamps clamp to
  the caller's now; junk stamps are 0.
- `bool_field`: real bool or fallback; `1` and
  `"true"` never launder into truth.
- `clamp_int_fields` / `clamp_number_fields` /
  `clamp_timestamp_fields`: copy of a row with
  the caller-named fields clamped (absent stays
  absent, input untouched), so a huge float in
  a known field cannot overflow a raw reader.
- `id_amount_rows`: signed kind/id/amount rows;
  negative amounts keep their sign, junk rows
  drop, list and amount capped.

Install: copy the folder, one preload line.
Tested by `tests/test_save_clean.gd`.
