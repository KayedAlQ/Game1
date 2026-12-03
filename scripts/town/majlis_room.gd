class_name MajlisRoom
extends Node3D
## The rebuilt majlis, inside (M13, design/gdd/majlis-bonds.md R1–R4, R7). A grey-box room built away
## from the square: cushions along three walls, a carpet, the coffee pot and a plate of dates by the
## head of the room, warm lanterns. The people gathered tonight sit around it; walk up to someone to
## sit with them. One shared room (Kayed 2026-12-03): the elders at the head, the host pours the coffee.
## Coffee and dates are presentation only (R7), never a mechanic.

signal sit_requested(person: String)
signal leave_requested

const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const INTERACTABLE_SCENE: PackedScene = preload("res://scenes/components/interactable.tscn")
const GROUP: StringName = &"town"
const SIZE: Vector3 = Vector3(14.0, 3.6, 11.0) ## inside: width (x), height, depth (z); the door is on +Z
## Where Humaid stands after stepping in (local), looking toward the head of the room (-Z).
const ENTRY: Vector3 = Vector3(0, 0.05, 3.6)
const PERSON_COLORS: Dictionary = {"mahra": 9, "umm_saif": 8}

var _guests: Node3D
var _seats: Array[Vector3] = []


func _ready() -> void:
	name = "MajlisRoom"
	_build()


func entry_position() -> Vector3:
	return to_global(ENTRY)


## Seats tonight's gathering (Mahra and Umm Saif at the head, then everyone else around the walls).
## `prompts`: person → the "Sit with …" prompt (it says whether there is a new talk).
func seat(people: Array[String], prompts: Dictionary) -> void:
	for c in _guests.get_children():
		c.name = String(c.name) + "_old"
		c.queue_free()
	for i in mini(people.size(), _seats.size()):
		var id: String = people[i]
		var at: Vector3 = _seats[i]
		var f := Node3D.new()
		f.name = "Guest_" + id
		_guests.add_child(f)
		f.position = at
		# Seated: a shorter body on the cushion, facing the middle of the room.
		f.look_at_from_position(to_global(at), to_global(Vector3(0, at.y, -0.5)), Vector3.UP)
		var r: ResidentDef = ResidentData.resident(id)
		var col: int = int(PERSON_COLORS.get(id, 6 if r and r.life_stage == &"child" else (7 if r and r.life_stage == &"elder" else 1)))
		_capsule(f, Vector3(0, 0.75, 0), 0.3, 1.1, col)
		_sphere(f, Vector3(0, 1.5, 0), 0.2, 6)
		if r and r.life_stage == &"child":
			f.scale = Vector3(0.75, 0.75, 0.75)
		var tag := Label3D.new()
		tag.text = BondRules.name_of(id)
		tag.position = Vector3(0, 2.0, 0)
		tag.pixel_size = 0.006
		tag.font_size = 48
		tag.outline_size = 10
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		f.add_child(tag)
		var it := INTERACTABLE_SCENE.instantiate() as Interactable
		it.name = "Sit"
		it.prompt_text = String(prompts.get(id, "Sit with " + BondRules.name_of(id)))
		it.position = Vector3(0, 1.0, 0)
		f.add_child(it)
		it.interacted.connect(func(_by: Node) -> void: sit_requested.emit(id))


func guest_node(person: String) -> Node3D:
	return _guests.get_node_or_null("Guest_" + person) as Node3D


func _build() -> void:
	var w: float = SIZE.x
	var h: float = SIZE.y
	var d: float = SIZE.z
	_box(self, "Floor", Vector3(0, -0.1, 0), Vector3(w + 1, 0.2, d + 1), 0)
	_box(self, "Roof", Vector3(0, h + 0.15, 0), Vector3(w + 1, 0.3, d + 1), 6)
	_box(self, "WallN", Vector3(0, h * 0.5, -d * 0.5 - 0.25), Vector3(w + 1, h, 0.5), 6)
	_box(self, "WallW", Vector3(-w * 0.5 - 0.25, h * 0.5, 0), Vector3(0.5, h, d), 6)
	_box(self, "WallE", Vector3(w * 0.5 + 0.25, h * 0.5, 0), Vector3(0.5, h, d), 6)
	for x: float in [-1.0, 1.0]: # the south wall, with the doorway in the middle
		_box(self, "WallS", Vector3(x * (w * 0.25 + 0.6), h * 0.5, d * 0.5 + 0.25), Vector3(w * 0.5 - 1.2, h, 0.5), 6)
	_box(self, "Lintel", Vector3(0, h - 0.5, d * 0.5 + 0.25), Vector3(2.4, 1.0, 0.5), 6)
	_mesh(self, "Door", Vector3(0, 1.3, d * 0.5 + 0.45), Vector3(2.4, 2.6, 0.1), 10)
	_mesh(self, "Carpet", Vector3(0, 0.02, -0.6), Vector3(w - 6.0, 0.04, d - 5.0), 9)
	_mesh(self, "CarpetBorder", Vector3(0, 0.015, -0.6), Vector3(w - 5.4, 0.03, d - 4.4), 5)
	# Cushions (floor seats with back rests) along the north, west and east walls.
	for side: Array in [[Vector3(0, 0, -d * 0.5 + 0.55), Vector3(w - 1.2, 0, 0.9), Vector3(0, 0, -d * 0.5 + 0.12)],
			[Vector3(-w * 0.5 + 0.55, 0, 0.2), Vector3(0.9, 0, d - 3.0), Vector3(-w * 0.5 + 0.12, 0, 0.2)],
			[Vector3(w * 0.5 - 0.55, 0, 0.2), Vector3(0.9, 0, d - 3.0), Vector3(w * 0.5 - 0.12, 0, 0.2)]]:
		var at: Vector3 = side[0]
		var sz: Vector3 = side[1]
		_mesh(self, "Cushion", at + Vector3(0, 0.15, 0), Vector3(sz.x, 0.3, sz.z), 3)
		var back: Vector3 = side[2]
		_mesh(self, "BackRest", back + Vector3(0, 0.55, 0), Vector3(maxf(sz.x, 0.25) if sz.x > 1 else 0.25, 0.5, maxf(sz.z, 0.25) if sz.z > 1 else 0.25), 1)
	# The coffee corner by the head of the room: the coffee pot on the coals, cups, a plate of dates.
	_cyl(self, "Coals", Vector3(-1.6, 0.1, -d * 0.5 + 2.1), 0.45, 0.2, 10)
	_cyl(self, "CoffeePot", Vector3(-1.6, 0.45, -d * 0.5 + 2.1), 0.16, 0.5, 5)
	var spout := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 0.16
	cone.height = 0.3
	spout.mesh = cone
	spout.position = Vector3(-1.6, 0.85, -d * 0.5 + 2.1)
	add_child(spout)
	ToonMaterial.apply(spout, PALETTE, 5, true, GROUP)
	for i in 4:
		_cyl(self, "Cup", Vector3(-0.9 + 0.18 * i, 0.06, -d * 0.5 + 2.3), 0.05, 0.1, 6)
	_cyl(self, "DatesPlate", Vector3(1.2, 0.05, -d * 0.5 + 2.2), 0.4, 0.06, 5)
	for i in 6:
		_sphere(self, Vector3(1.0 + 0.09 * (i % 3) * 2.0, 0.13, -d * 0.5 + 2.1 + 0.15 * float(i / 3)), 0.07, 1)
	# Warm lantern light (it is evening).
	for x: float in [-3.5, 3.5]:
		_cyl(self, "Lantern", Vector3(x, h - 0.6, -1.0), 0.15, 0.4, 5)
		var lamp := OmniLight3D.new()
		lamp.name = "LanternLight"
		lamp.position = Vector3(x, h - 0.9, -1.0)
		lamp.light_color = Color(1.0, 0.72, 0.42)
		lamp.light_energy = 3.0
		lamp.omni_range = 11.0
		add_child(lamp)
	var leave := INTERACTABLE_SCENE.instantiate() as Interactable
	leave.name = "LeavePoint"
	leave.prompt_text = "Leave the majlis"
	leave.position = Vector3(0, 1.0, d * 0.5 - 0.3)
	add_child(leave)
	leave.interacted.connect(func(_by: Node) -> void: leave_requested.emit())
	_guests = Node3D.new()
	_guests.name = "Guests"
	add_child(_guests)
	# Seats: the head of the room first (Umm Saif by the coffee, Mahra beside her), then the walls.
	_seats = [Vector3(-2.6, 0.0, -d * 0.5 + 0.7), Vector3(0.0, 0.0, -d * 0.5 + 0.7)]
	for x: float in [2.4, -4.8, 4.8]:
		_seats.append(Vector3(x, 0.0, -d * 0.5 + 0.7))
	for z: float in [-3.4, -1.8, -0.2, 1.4, 3.0]:
		_seats.append(Vector3(-w * 0.5 + 0.7, 0.0, z))
		_seats.append(Vector3(w * 0.5 - 0.7, 0.0, z))
	for x: float in [-3.6, 3.6, -5.6, 5.6]: # a second row in front of the head cushions
		_seats.append(Vector3(x, 0.0, -d * 0.5 + 1.8))


func _box(parent: Node3D, n: String, pos: Vector3, size: Vector3, idx: int) -> void:
	var body := StaticBody3D.new()
	body.name = n
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	parent.add_child(body)
	_mesh(body, "Mesh", Vector3.ZERO, size, idx)


func _mesh(parent: Node3D, n: String, pos: Vector3, size: Vector3, idx: int) -> void:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	ToonMaterial.apply(mi, PALETTE, idx, size.y > 0.2, GROUP)


func _cyl(parent: Node3D, n: String, pos: Vector3, r: float, h: float, idx: int) -> void:
	var mi := MeshInstance3D.new()
	mi.name = n
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	mi.mesh = cm
	mi.position = pos
	parent.add_child(mi)
	ToonMaterial.apply(mi, PALETTE, idx, h > 0.2, GROUP)


func _capsule(parent: Node3D, pos: Vector3, r: float, h: float, idx: int) -> void:
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = r
	cap.height = h
	mi.mesh = cap
	mi.position = pos
	parent.add_child(mi)
	ToonMaterial.apply(mi, PALETTE, idx, true, GROUP)


func _sphere(parent: Node3D, pos: Vector3, r: float, idx: int) -> void:
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = r
	sph.height = r * 2.0
	mi.mesh = sph
	mi.position = pos
	parent.add_child(mi)
	ToonMaterial.apply(mi, PALETTE, idx, r > 0.1, GROUP)
