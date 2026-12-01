extends SceneTree
## Render a scene and save a PNG. Needs a display (Xvfb in the cloud).
## Usage: godot --rendering-driver opengl3 --path . -s tools/screenshot.gd -- <scene.tscn> <out.png> [frames] [prop=value ...]
##   frames: optional positive integer (default 20).
##   prop=value: set on the scene root before it enters the tree. The property must exist on the
##   root and the value (parsed with str_to_var) must match its type, else exit 1.

var _frames: int = 20
var _out: String
var _count: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		_fail("needs: <scene> <out.png> [frames] [prop=value ...]")
		return
	var packed: PackedScene = load(args[0]) as PackedScene
	if packed == null:
		_fail("cannot load scene %s" % args[0])
		return
	_out = args[1]
	var rest: int = 2
	if args.size() > 2 and not args[2].contains("="):
		if not args[2].is_valid_int() or int(args[2]) < 1:
			_fail("frames must be a positive integer, got '%s'" % args[2])
			return
		_frames = int(args[2])
		rest = 3
	var scene: Node = packed.instantiate()
	var props: Dictionary = {}
	for p: Dictionary in scene.get_property_list():
		props[p["name"]] = p["type"]
	for i in range(rest, args.size()):
		var kv: PackedStringArray = args[i].split("=", true, 1)
		if kv.size() != 2 or kv[0].is_empty():
			_fail("bad override '%s' (expected prop=value)" % args[i])
			return
		if not props.has(kv[0]):
			_fail("unknown property '%s' on %s" % [kv[0], args[0]])
			return
		var value: Variant = str_to_var(kv[1])
		var want: int = props[kv[0]]
		if value == null or (typeof(value) != want and not (want == TYPE_FLOAT and typeof(value) == TYPE_INT)):
			_fail("bad value '%s' for %s (want %s)" % [kv[1], kv[0], type_string(want)])
			return
		scene.set(kv[0], value)
	root.add_child(scene)


func _process(_delta: float) -> bool:
	_count += 1
	if _count == _frames:
		var img: Image = root.get_viewport().get_texture().get_image()
		var err: Error = img.save_png(_out)
		print("SHOT %s -> %s" % [_out, error_string(err)])
		quit(0 if err == OK else 1)
	return false


func _fail(msg: String) -> void:
	push_error("SCREENSHOT FAIL: " + msg)
	quit(1)
