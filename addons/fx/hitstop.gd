extends Node
## Slow the game to time_scale 0.05 for a few physics frames on a
## big hit; it is slow motion, not a freeze. Frame-counted, not
## timer-based. Copied from the Hero3D toolbox fx addon
## (2026-12-25) with the guards its own header named: freeze(0)
## or a negative count is a no-op instead of stranding
## time_scale at 0.05, leaving the tree mid-freeze restores
## time_scale so a scene exit can never slow the whole game,
## and a second freeze() while one runs is ignored instead of
## extending it.

var _frames_left := 0


func freeze(frames := 3) -> void:
	if frames <= 0 or _frames_left > 0:
		return
	_frames_left = frames
	Engine.time_scale = 0.05


func _physics_process(_delta: float) -> void:
	if _frames_left <= 0:
		return
	_frames_left -= 1
	if _frames_left == 0:
		Engine.time_scale = 1.0


func _exit_tree() -> void:
	if _frames_left > 0:
		_frames_left = 0
		Engine.time_scale = 1.0
