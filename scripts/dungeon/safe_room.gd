class_name SafeRoom
extends Node3D
## A safe room (M08 playtest: "you go to a wall and it creates a full safe room, a whole separate
## room"). Built as a door in any rock wall; the door leads into this room, which stands apart from
## the section (POCKET_ORIGIN, far outside the map) so no enemy can ever follow. Inside: the camp
## (SafeSpot: short rest, save, the way home), the party board (swap companions) and the door back.
## Entering/leaving fades the screen and moves Humaid; the room is rebuilt from the save.

signal entered
signal left

const POCKET_ORIGIN: Vector3 = Vector3(400, 0, 400) ## far outside every section
const SIZE: Vector3 = Vector3(14, 5, 14) ## roomy enough for the follow camera
const FADE: float = 0.18

var camp: SafeSpot
var party_menu: PartyMenu
var _return_point: Vector3
var _return_yaw: float
var _fade: ColorRect
var _busy: bool = false


func _ready() -> void:
	position = POCKET_ORIGIN
	_build()


## Where Humaid stands when he comes in (field space).
func entry_point() -> Vector3:
	return POCKET_ORIGIN + Vector3(0, 0.05, SIZE.z * 0.5 - 4.5)


func is_inside(p: Vector3) -> bool:
	return absf(p.y - POCKET_ORIGIN.y) < 6.0 and absf(p.x - POCKET_ORIGIN.x) < SIZE.x * 0.5 + 1.0 \
		and absf(p.z - POCKET_ORIGIN.z) < SIZE.z * 0.5 + 1.0


## Through the door: remember where to come back to (in front of the door, facing away from it).
func enter(h: HumaidController, back_to: Vector3, back_yaw: float) -> void:
	if _busy or h == null:
		return
	_return_point = back_to
	_return_yaw = back_yaw
	_move(h, entry_point(), PI, func() -> void: entered.emit())


func leave(h: HumaidController) -> void:
	if _busy or h == null:
		return
	var to: Vector3 = _return_point if _return_point != Vector3.ZERO else POCKET_ORIGIN
	_move(h, to, _return_yaw, func() -> void:
		h.set_invulnerable(1.0)
		left.emit())


## Sets where "leave" goes (a load inside the room has no remembered door).
func set_return(p: Vector3, yaw: float) -> void:
	_return_point = p
	_return_yaw = yaw


func _move(h: HumaidController, to: Vector3, yaw: float, done: Callable) -> void:
	_busy = true
	h.input_enabled = false
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, FADE)
	tw.tween_callback(func() -> void:
		h.global_position = to
		h.velocity = Vector3.ZERO
		(h.get_node("Visual") as Node3D).rotation.y = yaw
		h.reset_physics_interpolation()
		if h.camera_rig:
			h.camera_rig.snap_to_target())
	tw.tween_property(_fade, "color:a", 0.0, FADE)
	tw.tween_callback(func() -> void:
		h.input_enabled = true
		_busy = false
		done.call())


func _build() -> void:
	var half: Vector3 = SIZE * 0.5
	DungeonKit.box(self, "Floor", Vector3(0, -0.25, 0), Vector3(SIZE.x, 0.5, SIZE.z), 7, true, false)
	DungeonKit.box(self, "Ceiling", Vector3(0, SIZE.y + 0.25, 0), Vector3(SIZE.x, 0.5, SIZE.z), 6, true, false)
	for s in [-1.0, 1.0]:
		DungeonKit.box(self, "WallX", Vector3(s * (half.x + 0.25), half.y, 0), Vector3(0.5, SIZE.y, SIZE.z), 6, true, false)
		DungeonKit.box(self, "WallZ", Vector3(0, half.y, s * (half.z + 0.25)), Vector3(SIZE.x, SIZE.y, 0.5), 6, true, false)
	# Rugs and cushions: the warm, lived-in look of a majlis corner (never withered).
	for p: Array in [[Vector3(-2.5, 0.02, -1.5), Vector3(3.0, 0.04, 2.2), 9], [Vector3(2.5, 0.02, -1.5), Vector3(2.2, 0.04, 2.2), 4]]:
		var rug := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[1]
		rug.mesh = bm
		rug.position = p[0]
		add_child(rug)
		ToonMaterial.apply(rug, DungeonKit.PALETTE, p[2], false, &"rest")
	for x in [-3.6, -1.4]:
		var cushion := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(1.0, 0.35, 0.7)
		cushion.mesh = cb
		cushion.position = Vector3(x, 0.2, -3.2)
		add_child(cushion)
		ToonMaterial.apply(cushion, DungeonKit.PALETTE, 9, true, &"rest")
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.0, 0)
	lamp.light_color = Color(1.0, 0.78, 0.5)
	lamp.light_energy = 1.6
	lamp.omni_range = 12.0
	add_child(lamp)
	camp = SafeSpot.new()
	camp.name = "Camp"
	camp.title = "Safe room"
	camp.position = Vector3(-2.5, 0, -1.5)
	add_child(camp)
	party_menu = PartyMenu.new()
	party_menu.name = "PartyMenu"
	add_child(party_menu)
	_interactable("PartyBoard", Vector3(2.5, 0, -1.5), "Change the party", func(_by: Node) -> void: party_menu.open())
	_interactable("Exit", Vector3(0, 0, half.z - 1.0), "Leave the safe room",
		func(by: Node) -> void: leave(by as HumaidController))
	var board := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1.2, 1.4, 0.12)
	board.mesh = b
	board.position = Vector3(2.5, 1.0, -3.8)
	add_child(board)
	ToonMaterial.apply(board, DungeonKit.PALETTE, 1, true, &"rest")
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
