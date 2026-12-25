extends Resource
## id -> AudioStream. There is no built-in source order or default
## folder here; the caller decides the order (the gym calls
## make_placeholders() first, then load_from_folder(), so real files
## overwrite the synth placeholders). tone() is a plain-tone helper
## with no caller in the game. make_placeholders() replaces the whole
## sounds dictionary, so call it before loading files, not after.
## To design a sound by ear, use jsfxr (https://sfxr.me/) and export
## a .wav into the folder the caller loads from.

const Synth := preload("synth.gd")

@export var sounds := {}

static func tone(freq: float, duration: float, volume := 0.5) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / rate
		var env := 1.0 - t / duration
		var v := sin(TAU * freq * t) * env * volume
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream

## Load one real file. Returns true when it loaded; a missing or
## unreadable file leaves the existing sound (or nothing) in place.
func load_file(id: String, path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var stream: AudioStream = load(path)
	if stream == null:
		return false
	sounds[id] = stream
	return true

## Load every .wav and .ogg in a folder, keyed by file name without the
## extension. A .json file holding sfxr parameters (with wave_type) is
## also loaded, through Synth.from_sfxr(). Returns how many loaded.
## Files that fail to load are skipped, so a bad file never breaks
## the rest.
func load_from_folder(folder: String) -> int:
	var loaded := 0
	var dir := DirAccess.open(folder)
	if dir == null:
		return 0
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			var ext := file_name.get_extension().to_lower()
			if ext == "json":
				var params: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file_name)))
				if params is Dictionary and params.has("wave_type"):
					sounds[file_name.get_basename()] = Synth.from_sfxr(params)
					loaded += 1
			if ext == "wav" or ext == "ogg":
				var id := file_name.get_basename()
				if load_file(id, folder.path_join(file_name)):
					loaded += 1
		file_name = dir.get_next()
	dir.list_dir_end()
	return loaded

func make_placeholders() -> void:
	sounds = {
		"hit": Synth.preset("hit"),
		"swing": Synth.preset("swing"),
		"pickup": Synth.preset("pickup"),
		"craft": Synth.preset("craft"),
		"level": Synth.preset("level"),
		"click": Synth.preset("click"),
		"shoot": Synth.preset("shoot"),
		"explode": Synth.preset("explode"),
		"firecracker_fuse": Synth.preset("firecracker_fuse"),
		"firecracker_pop": Synth.preset("firecracker_pop"),
		"bomb_fuse": Synth.preset("bomb_fuse"),
		"bomb_boom": Synth.preset("bomb_boom"),
		"rocket_whoosh": Synth.preset("rocket_whoosh"),
		"jump": Synth.preset("jump"),
		"die": Synth.preset("die"),
		"gem_drop": Synth.preset("gem_drop"),
		"coin_caught": Synth.preset("coin_caught"),
		"gem_pickup": Synth.preset("gem_pickup"),
	}
