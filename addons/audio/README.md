# Audio

A sound bank and a pooled manager. Sounds overlap instead of cutting
each other off, and an unknown id is silence, not a crash. Nothing
here is an autoload or a `class_name`: preload the scripts and
instantiate them, the way `demo/gym.gd` does.

```gdscript
const SoundBank := preload("res://addons/audio/sound_bank.gd")
const AudioManager := preload("res://addons/audio/audio_manager.gd")
var audio := AudioManager.new()
var bank := SoundBank.new()
bank.make_placeholders()
bank.load_from_folder("res://data/sfx")
bank.load_from_folder("res://data/sounds")
audio.bank = bank
add_child(audio)
```

- `sound_bank.gd` (a `Resource`): id -> AudioStream in `sounds`.
  `make_placeholders()` fills eighteen ids (hit, swing, pickup,
  craft, level, click, shoot, firecracker_fuse,
  firecracker_pop, bomb_fuse, bomb_boom, rocket_whoosh,
  explode, jump, die, gem_drop, coin_caught, gem_pickup)
  with procedural presets
  from `synth.gd`, so the game has sound with no binary assets.
  `load_from_folder(folder)` then overrides by file name: `.json`
  files with a `wave_type` key become sfxr-style synth sounds (that
  is what `data/sfx/` holds), and `.wav`/`.ogg` files load as
  streams. Later loads win, so in the gym real files in
  `data/sounds/` beat the `data/sfx/` presets, which beat the
  placeholders. `load_file(id, path)` loads one file and leaves the
  existing sound in place when the file is missing or unreadable.
- `synth.gd`: `make(params)` builds an `AudioStreamWAV` from wave,
  frequency, slide, duration, volume, attack and decay;
  `preset(id)` is the tuned set above; `from_sfxr(params)` renders
  the JSON jsfxr shows. Static functions on a preloaded script.
- `audio_manager.gd` (a `Node`): `play(id)` for 2D,
  `play_at(id, position)` for positional 3D, `play_music(stream)` /
  `play_playlist(streams)` / `stop_music()` for music (a track or
  playlist already playing is not restarted), `set_sfx_volume(v)`,
  `set_music_volume(v)`, `set_volume(v)`, and `set_muted()` /
  `is_muted()` on the master bus. Pool sizes are `sfx_count` (16)
  and `spatial_count` (8); when every player is busy the first one
  is reused, and an empty pool is silence. Bus routing is caller
  vars: set `sfx_bus`/`music_bus` to AudioServer bus names
  ("SFX"/"Music") before adding to the tree; empty or unknown
  names fall back to Master. `spatial_max_distance` (30) and
  `spatial_unit_size` (1) tune the 3D pool; junk reads safe.
  Set `bank` before use: with no bank, every id is silence.
- Wire instance signals to it, not globals: the hero's Health node
  `damaged` -> `audio.play("hit")`, its Attacker node `attacked` ->
  swing or shoot, its Inventory node `changed` -> pickup. The gym
  also wires jump, die, level and craft the same way.
