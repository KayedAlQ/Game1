class_name LadderClimb
extends Node3D
## A built ladder (M08): rungs up a cliff face and two interactables, "Climb up" at the foot and
## "Climb down" at the top. Climbing moves Humaid smoothly between the two points (controls off
## meanwhile). `foot` and `top` are local positions on the ground at each end; `face` is the
## local point at the cliff face where the rungs stand.

signal climbed(up: bool)

const CLIMB_TIME: float = 0.9

var foot: Vector3
var top: Vector3
var face: Vector3
var _climbing: bool = false


func _ready() -> void:
	_add_point("ClimbUp", foot, "Climb up", true)
	_add_point("ClimbDown", top, "Climb down", false)


## Builds the ladder's look under `holder` (call before adding; Buildable ghosts these meshes).
static func make(foot_pos: Vector3, top_pos: Vector3, face_pos: Vector3) -> LadderClimb:
	var l := LadderClimb.new()
	l.name = "Ladder"
	l.foot = foot_pos
	l.top = top_pos
	l.face = face_pos
	var height: float = top_pos.y - foot_pos.y + 1.0
	var along := Vector3(top_pos.x - foot_pos.x, 0, top_pos.z - foot_pos.z).normalized()
	var across := Vector3(-along.z, 0, along.x)
	for s in [-1.0, 1.0]:
		var rail := Vector3(0.12, height, 0.12)
		DungeonKit.box(l, "LadderRail", face_pos + across * 0.4 * s + Vector3(0, foot_pos.y + height * 0.5, 0),
			rail, DungeonKit.WOOD_COLOR, false, true)
	var rungs: int = int(height / 0.4)
	for i in rungs:
		var size := across.abs() * 0.8 + along.abs() * 0.08 + Vector3(0, 0.08, 0)
		DungeonKit.box(l, "Rung", face_pos + Vector3(0, foot_pos.y + 0.3 + i * 0.4, 0), size,
			DungeonKit.ROPE_COLOR, false, false)
	return l


func is_climbing() -> bool:
	return _climbing


## Moves `h` to the other end. Returns false if already climbing.
func climb(h: HumaidController, up: bool) -> bool:
	if _climbing or h == null:
		return false
	var field: DungeonField = _field()
	if field and not field.begin_travel(self):
		return false # someone else owns Humaid (M08 review #3/#5)
	if field == null:
		h.input_enabled = false
	_climbing = true
	h.set_physics_process(false)
	var from: Vector3 = h.global_position
	var mid: Vector3 = to_global(face) + Vector3(0, (top.y if up else foot.y), 0)
	var to: Vector3 = to_global(top if up else foot) + Vector3.UP * 0.05
	var tw := create_tween()
	tw.tween_property(h, "global_position", Vector3(mid.x, from.y, mid.z), CLIMB_TIME * 0.2)
	tw.tween_property(h, "global_position", mid, CLIMB_TIME * 0.6)
	tw.tween_property(h, "global_position", to, CLIMB_TIME * 0.2)
	tw.tween_callback(func() -> void:
		h.velocity = Vector3.ZERO
		h.set_physics_process(true) # always: physics must come back even if superseded
		h.reset_physics_interpolation()
		_climbing = false
		if field:
			field.end_travel(self)
		else:
			h.input_enabled = true
		climbed.emit(up))
	return true


func _field() -> DungeonField:
	var n: Node = get_parent()
	while n and not (n is DungeonField):
		n = n.get_parent()
	return n as DungeonField


func _add_point(node_name: String, pos: Vector3, label: String, up: bool) -> void:
	var it := Interactable.new()
	it.name = node_name
	it.position = pos + Vector3.UP * 0.9
	var cs := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	cs.shape = sphere
	it.add_child(cs)
	it.prompt_text = label
	add_child(it)
	it.interacted.connect(func(by: Node) -> void: climb(by as HumaidController, up))
