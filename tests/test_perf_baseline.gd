extends GutTest
## The perf scene must match the MASTER_PLAN budget (≈150k tris, ≈400 meshes).


func test_budget_shape() -> void:
	var scene: Node3D = load("res://scenes/main/perf_baseline.tscn").instantiate()
	add_child_autofree(scene)
	var meshes: int = 0
	for c in scene.get_children():
		if c is MeshInstance3D and c.name != "Ground":
			meshes += 1
	assert_between(meshes, 380, 420, "mesh count")
	assert_between(scene.triangle_count(), 140000, 170000, "triangles")
