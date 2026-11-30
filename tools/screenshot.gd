extends SceneTree
## Render a scene and save a PNG. Needs a display (Xvfb in the cloud).
## Usage: godot --rendering-driver opengl3 --path . -s tools/screenshot.gd -- res://scene.tscn out.png [frames]

var _frames: int = 20
var _out: String
var _count: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("screenshot.gd needs: <scene> <out.png> [frames]")
		quit(1)
		return
	_out = args[1]
	if args.size() > 2:
		_frames = int(args[2])
	root.add_child((load(args[0]) as PackedScene).instantiate())


func _process(_delta: float) -> bool:
	_count += 1
	if _count == _frames:
		var img: Image = root.get_viewport().get_texture().get_image()
		var err: Error = img.save_png(_out)
		print("SHOT %s -> %s" % [_out, error_string(err)])
		quit(0 if err == OK else 1)
	return false
