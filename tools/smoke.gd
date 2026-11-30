extends SceneTree
## Smoke test: load each scene given after `--`, run it for FRAMES frames, quit.
## The calling script fails the run if any ERROR appears in the output.
## Usage: godot --headless --path . -s tools/smoke.gd -- res://a.tscn res://b.tscn

const FRAMES: int = 30

var _scenes: PackedStringArray
var _index: int = -1
var _frames_left: int = 0
var _current: Node


func _initialize() -> void:
	_scenes = OS.get_cmdline_user_args()
	if _scenes.is_empty():
		push_error("SMOKE no scenes given")
		quit(1)
		return
	_next()


func _process(_delta: float) -> bool:
	_frames_left -= 1
	if _frames_left <= 0:
		_next()
	return false


func _next() -> void:
	if _current:
		_current.queue_free()
		_current = null
	_index += 1
	if _index >= _scenes.size():
		print("SMOKE DONE %d scenes" % _scenes.size())
		quit(0)
		return
	var path: String = _scenes[_index]
	var packed: PackedScene = load(path)
	if packed == null:
		push_error("SMOKE could not load %s" % path)
		quit(1)
		return
	_current = packed.instantiate()
	root.add_child(_current)
	print("SMOKE running %s" % path)
	_frames_left = FRAMES
