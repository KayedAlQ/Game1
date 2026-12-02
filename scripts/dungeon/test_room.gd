extends DungeonField
## Grey-box dungeon room for M06: patrolling crawlers, Humaid's hammer strike and the
## field → battle → field round trip. All behaviour lives in DungeonField; this builds the room.

const HALF: float = 13.0
const SAFE_SPOT_POS: Vector3 = Vector3(-3.5, 0.0, 10.5) ## beside the entrance, where Humaid starts


func safe_spot_position() -> Vector3:
	return SAFE_SPOT_POS


func _build_world() -> void:
	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	_box(world, "Floor", Vector3(0, -0.2, 0), Vector3(26, 0.4, 26), 7) # mud-brick, withered
	_box(world, "WallN", Vector3(0, 1.75, -HALF - 0.25), Vector3(26.5, 3.5, 0.5), 6)
	_box(world, "WallS", Vector3(0, 1.75, HALF + 0.25), Vector3(26.5, 3.5, 0.5), 6)
	_box(world, "WallW", Vector3(-HALF - 0.25, 1.75, 0), Vector3(0.5, 3.5, 26), 6)
	_box(world, "WallE", Vector3(HALF + 0.25, 1.75, 0), Vector3(0.5, 3.5, 26), 6)
	# Line-of-sight play: low walls (block sight, 1.2 m) and a tall divider.
	_box(world, "LowWallA", Vector3(-5, 0.6, -2), Vector3(5, 1.2, 0.5), 6)
	_box(world, "LowWallB", Vector3(6, 0.6, 1), Vector3(0.5, 1.2, 5), 6)
	_box(world, "Divider", Vector3(2, 1.5, -8), Vector3(0.6, 3, 6), 6)
	for p: Vector2 in [Vector2(-8, -8), Vector2(8, -10), Vector2(-9, 5), Vector2(4, 4), Vector2(-2, -5)]:
		var pillar := StaticBody3D.new()
		pillar.name = "Pillar"
		pillar.position = Vector3(p.x, 1.75, p.y)
		pillar.collision_layer = 1
		pillar.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.5
		shape.height = 3.5
		cs.shape = shape
		pillar.add_child(cs)
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.5
		cm.bottom_radius = 0.5
		cm.height = 3.5
		mi.mesh = cm
		pillar.add_child(mi)
		world.add_child(pillar)
		ToonMaterial.apply(mi, PALETTE, 7, true, GROUP)


