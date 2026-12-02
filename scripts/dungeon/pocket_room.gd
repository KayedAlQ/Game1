class_name PocketRoom
extends Node3D
## A room built through a door in a dungeon wall (M08 playtests). It stands apart from the section
## (POCKET_BASE + one slot per kind, far outside the map) so no enemy can follow. Entering/leaving
## fades the screen and moves Humaid. Subclasses add their contents in _furnish().
## Kinds: SafeRoom (camp + party board), PitRoom (fights on demand + daily chest), ShelterRoom
## (lost people wait here), MaqhaRoom (coffee house: daily Grit), StoreRoom (stash materials).

signal entered
signal left

const POCKET_BASE: Vector3 = Vector3(400, 0, 400) ## far outside every section
const SLOT_SPACING: float = 40.0
const FADE: float = 0.18

var size: Vector3 = Vector3(14, 5, 14) ## roomy enough for the follow camera
var title: String = "Room"
## Each kind looks different at a glance (placeholder grey-box colours, town palette indices).
var floor_color: int = 7
var wall_color: int = 6
var slot: int = 0 ## which pocket slot (one per room kind)
var scene_key: String = "" ## the field scene (for per-area daily flags)
var _return_point: Vector3
var _return_yaw: float
var _fade: ColorRect
var _busy: bool = false
var _tween: Tween


func _exit_tree() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()


func origin() -> Vector3:
	return POCKET_BASE + Vector3(SLOT_SPACING * slot, 0, 0)


func _ready() -> void:
	position = origin()
	_build_shell()
	_furnish()


## Subclasses: add the room's contents (local space; floor at y = 0, door wall at +z).
func _furnish() -> void:
	pass


## Where Humaid stands when he comes in (field space).
func entry_point() -> Vector3:
	return origin() + Vector3(0, 0.05, size.z * 0.5 - 4.5)


func is_inside(p: Vector3) -> bool:
	var o: Vector3 = origin()
	return absf(p.y - o.y) < 6.0 and absf(p.x - o.x) < size.x * 0.5 + 1.0 and absf(p.z - o.z) < size.z * 0.5 + 1.0


## Through the door: remember where to come back to (in front of the door, facing away from it).
func enter(h: HumaidController, back_to: Vector3, back_yaw: float) -> void:
	if _busy or h == null:
		return
	_return_point = back_to
	_return_yaw = back_yaw
	_move(h, entry_point(), PI, func() -> void:
		var field := get_parent() as DungeonField
		if field:
			field.show_message("%s. The way out is the door behind you." % title)
		entered.emit())


func leave(h: HumaidController) -> void:
	if _busy or h == null:
		return
	var to: Vector3 = _return_point if _return_point != Vector3.ZERO else origin()
	_move(h, to, _return_yaw, func() -> void:
		h.set_invulnerable(1.0)
		left.emit())


## Sets where "leave" goes (a load or a battle inside the room has no remembered door).
func set_return(p: Vector3, yaw: float) -> void:
	_return_point = p
	_return_yaw = yaw


## Moves Humaid through the door under the field's travel lock (M08 review #3): refused while
## anything else owns him; if a hand-off takes over mid-fade, he is not moved and not given back.
func _move(h: HumaidController, to: Vector3, yaw: float, done: Callable) -> void:
	var field := get_parent() as DungeonField
	if field and not field.begin_travel(self):
		return
	if field == null:
		h.input_enabled = false
	_busy = true
	_tween = create_tween()
	var tw := _tween
	tw.tween_property(_fade, "color:a", 1.0, FADE)
	tw.tween_callback(func() -> void:
		if field and field.travel_owner() != self:
			return
		h.global_position = to
		h.velocity = Vector3.ZERO
		(h.get_node("Visual") as Node3D).rotation.y = yaw
		h.reset_physics_interpolation()
		if h.camera_rig:
			h.camera_rig.snap_to_target())
	tw.tween_property(_fade, "color:a", 0.0, FADE)
	tw.tween_callback(func() -> void:
		_busy = false
		if field:
			if field.travel_owner() != self:
				return # superseded: whoever took over owns Humaid now
			field.end_travel(self)
		else:
			h.input_enabled = true
		done.call())


func _build_shell() -> void:
	var half: Vector3 = size * 0.5
	_box_warm("Floor", Vector3(0, -0.25, 0), Vector3(size.x, 0.5, size.z), floor_color)
	_box_warm("Ceiling", Vector3(0, size.y + 0.25, 0), Vector3(size.x, 0.5, size.z), wall_color)
	for s in [-1.0, 1.0]:
		_box_warm("WallX", Vector3(s * (half.x + 0.25), half.y, 0), Vector3(0.5, size.y, size.z), wall_color)
		_box_warm("WallZ", Vector3(0, half.y, s * (half.z + 0.25)), Vector3(size.x, size.y, 0.5), wall_color)
	# The room's name on the far wall, and a real exit door (with a sign) in the wall you came in by.
	var name_sign := sign_label(title, 120)
	name_sign.position = Vector3(0, size.y - 1.2, -half.z + 0.05)
	add_child(name_sign)
	_prop("ExitJambL", Vector3(-0.85, 1.2, half.z - 0.1), Vector3(0.2, 2.4, 0.2), 1)
	_prop("ExitJambR", Vector3(0.85, 1.2, half.z - 0.1), Vector3(0.2, 2.4, 0.2), 1)
	_prop("ExitLintel", Vector3(0, 2.45, half.z - 0.1), Vector3(1.9, 0.25, 0.25), 1)
	_prop("ExitDoor", Vector3(0, 1.1, half.z - 0.03), Vector3(1.5, 2.2, 0.06), 5, false)
	var exit_sign := sign_label("Exit", 72)
	exit_sign.position = Vector3(0, 3.0, half.z - 0.05)
	exit_sign.rotation.y = PI # faces into the room
	add_child(exit_sign)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, size.y - 1.5, 0)
	lamp.light_color = Color(1.0, 0.78, 0.5)
	lamp.light_energy = 1.6
	lamp.omni_range = 14.0
	add_child(lamp)
	_interactable("Exit", Vector3(0, 0, half.z - 1.0), "Leave the " + title.to_lower(),
		func(by: Node) -> void: leave(by as HumaidController))
	var layer := CanvasLayer.new()
	layer.layer = 110
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.03, 0.02, 0.06, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)


func _interactable(node_name: String, at: Vector3, label: String, cb: Callable) -> Interactable:
	var it := Interactable.new()
	it.name = node_name
	it.position = at + Vector3(0, 0.9, 0)
	var cs := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	cs.shape = sphere
	it.add_child(cs)
	it.prompt_text = label
	add_child(it)
	it.interacted.connect(cb)
	return it


## A big flat sign (Label3D) facing +z; placeholder signage so rooms read at a glance.
static func sign_label(text: String, font_size: int) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = font_size
	l.pixel_size = 0.006
	l.outline_size = 18
	l.modulate = Color(1.0, 0.88, 0.6)
	l.outline_modulate = Color(0.08, 0.05, 0.04)
	l.double_sided = false
	return l


func _box_warm(node_name: String, at: Vector3, box_size: Vector3, color: int) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = at
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = box_size
	cs.shape = bs
	body.add_child(cs)
	add_child(body)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box_size
	mi.mesh = bm
	body.add_child(mi)
	ToonMaterial.apply(mi, DungeonKit.PALETTE, color, false, &"rest")


## A flat or raised warm prop (never withered).
func _prop(node_name: String, at: Vector3, box_size: Vector3, color: int, outline: bool = true) -> void:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = box_size
	mi.mesh = bm
	mi.position = at
	add_child(mi)
	ToonMaterial.apply(mi, DungeonKit.PALETTE, color, outline, &"rest")


## A once-per-day flag for this area: true if it was already used today; marks it used otherwise.
func _use_today(flag_name: String) -> bool:
	var key := StringName("%s:%s" % [flag_name, scene_key])
	if int(GameState.get_flag(key, 0)) == Calendar.day():
		return true
	GameState.set_flag(key, Calendar.day())
	return false
