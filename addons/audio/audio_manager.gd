extends Node
## Pool of players so sounds overlap instead of cutting each other off,
## up to the pool size (8 SFX, 4 spatial by default): when every player
## is busy, player 0 is stolen and its sound is cut off. Unknown ids are
## ignored, so a missing sound is silence, not a crash.
## Bus routing is caller vars: sfx_bus/music_bus name
## AudioServer buses ("SFX"/"Music" in a game that has
## them); empty or unknown names fall back to Master,
## so a game with no bus layout still just works.
## spatial_max_distance/spatial_unit_size tune the 3D
## pool; junk values read safe defaults.

@export var bank: Resource
@export var sfx_count := 16
@export var spatial_count := 8
@export var sfx_bus := ""
@export var music_bus := ""
@export var spatial_max_distance := 30.0
@export var spatial_unit_size := 1.0
var _players: Array[AudioStreamPlayer] = []
var _spatial: Array[AudioStreamPlayer3D] = []
var _music: AudioStreamPlayer
var _playlist: Array = []
var _playlist_index := 0

## A bus name the project does not have is Master,
## never an error spam or a silent dead route.
static func clean_bus(bus: String) -> String:
	if bus != "" and AudioServer.get_bus_index(bus) >= 0:
		return bus
	return "Master"

static func clean_spatial(value: float,
		fallback: float) -> float:
	if is_finite(value) and value > 0.0:
		return value
	return fallback

func _ready() -> void:
	for i in range(sfx_count):
		var p := AudioStreamPlayer.new()
		p.bus = clean_bus(sfx_bus)
		add_child(p)
		_players.append(p)
	for i in range(spatial_count):
		var p := AudioStreamPlayer3D.new()
		p.bus = clean_bus(sfx_bus)
		p.max_distance = clean_spatial(
			spatial_max_distance, 30.0)
		p.unit_size = clean_spatial(
			spatial_unit_size, 1.0)
		add_child(p)
		_spatial.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = clean_bus(music_bus)
	add_child(_music)

func play(id: String) -> void:
	var stream: AudioStream = bank.sounds.get(id) if bank else null
	if stream == null or _players.is_empty():
		return
	for p in _players:
		if not p.playing:
			p.stream = stream
			p.play()
			return
	_players[0].stream = stream
	_players[0].play()

func play_at(id: String, position: Vector3) -> void:
	var stream: AudioStream = bank.sounds.get(id) if bank else null
	if stream == null or _spatial.is_empty():
		return
	for p in _spatial:
		if not p.playing:
			p.stream = stream
			p.global_position = position
			p.play()
			return
	_spatial[0].stream = stream
	_spatial[0].global_position = position
	_spatial[0].play()

func play_music(stream: AudioStream) -> void:
	if _music == null:
		return
	# The music plays while the game is on, period. Death and respawn
	# re-emit game start, but the track must not restart: if this same
	# stream is already playing, this is a no-op and it keeps going.
	if _music.playing and _music.stream == stream:
		return
	# Loop the track: an mp3 loops on its own flag, and the finished
	# signal restarts it as a backstop. Limit: this does not clear a
	# playlist set by play_playlist(), so a non-mp3 track played after
	# a playlist jumps to the next playlist track when it finishes
	# instead of repeating itself.
	if stream is AudioStreamMP3:
		stream.loop = true
	if not _music.finished.is_connected(_on_music_finished):
		_music.finished.connect(_on_music_finished)
	_music.stream = stream
	_music.play()

## Play a fixed-order playlist on loop: track one, track two,
## back to track one. Death and respawn never restart it.
func play_playlist(streams: Array) -> void:
	if _music == null:
		return
	if streams.is_empty():
		return
	if _music.playing and _playlist == streams:
		return
	_playlist = streams.duplicate()
	_playlist_index = 0
	for stream in _playlist:
		if stream is AudioStreamMP3:
			stream.loop = false
	if not _music.finished.is_connected(_on_music_finished):
		_music.finished.connect(_on_music_finished)
	_music.stream = _playlist[0]
	_music.play()

func _on_music_finished() -> void:
	if not _playlist.is_empty():
		_playlist_index = (_playlist_index + 1) % _playlist.size()
		_music.stream = _playlist[_playlist_index]
		_music.play()
	elif _music.stream != null:
		_music.play()

func stop_music() -> void:
	if _music != null:
		_music.stop()

func set_sfx_volume(v: float) -> void:
	for p in _players:
		p.volume_db = linear_to_db(clampf(v, 0.0, 1.0))
	for p in _spatial:
		p.volume_db = linear_to_db(clampf(v, 0.0, 1.0))

func set_music_volume(v: float) -> void:
	if _music != null:
		_music.volume_db = linear_to_db(clampf(v, 0.0, 1.0))

func set_volume(v: float) -> void:
	set_sfx_volume(v)
	set_music_volume(v)

func set_muted(muted: bool) -> void:
	AudioServer.set_bus_mute(0, muted)

func is_muted() -> bool:
	return AudioServer.is_bus_mute(0)

func active_players() -> int:
	var n := 0
	for p in _players:
		if p.playing:
			n += 1
	for p in _spatial:
		if p.playing:
			n += 1
	return n
