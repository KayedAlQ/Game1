extends GutTest
## The perf scene must match the MASTER_PLAN budget (≈150k tris, ≈400 meshes).

const PerfBaseline := preload("res://scripts/main/perf_baseline.gd")


func test_budget_shape() -> void:
	var scene := load("res://scenes/main/perf_baseline.tscn").instantiate() as PerfBaseline
	assert_not_null(scene, "perf scene root uses perf_baseline.gd")
	add_child_autofree(scene)
	assert_eq(scene.instance_count(), 400)
	assert_between(scene.triangle_count(), 140000, 170000, "triangles")
