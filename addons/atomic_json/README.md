# atomic_json

Leaf addon, zero dependencies. Static JSON persistence that
survives a crash mid-write:

```gdscript
const AtomicJson := preload("res://addons/atomic_json/atomic_json.gd")
AtomicJson.write("user://settings.json", {"volume": 0.8})
var data: Dictionary = AtomicJson.read("user://settings.json")
```

- `write(path, data, indent := "") -> bool`: writes
  `path + ".tmp"`, then renames over `path`, so a crash leaves
  the old file or the new one, not a torn one, as far as the
  rename is atomic. The temp file is flushed before the
  rename and removed on any failure, so a failed write
  never leaves a stray `.tmp` behind or reports success
  for bytes that never reached the file. Missing parent
  directories are created.
- `read(path) -> Dictionary`: safe parse; a missing file,
  non-object JSON, or any parse failure returns `{}`.

Copy this folder alone into any project. The save manager,
settings, procgen composer, input bindings/compliance,
localizer and services all persist through it. It used to live
in `addons/save/`; `res://addons/save/atomic_json.gd` remains
as a compatibility shim extending this file, so old preloads
keep working unchanged.

Junk data is refused, never silently mangled: NAN/INF, objects, engine value types (Vector2, Color), non-string keys, and cyclic or absurdly deep structures make `write()` return false with the old file untouched and no stray `.tmp`. Packed numeric/string arrays round-trip as arrays. `read()` cleans a hand-edited non-finite float (`1e99999`) to null. Indent caps at 16 chars.
