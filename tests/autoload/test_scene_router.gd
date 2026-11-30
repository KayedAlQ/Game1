extends GutTest


func test_go_to_missing_scene_returns_error() -> void:
	var err: Error = SceneRouter.go_to("res://does/not/exist.tscn")
	assert_ne(err, OK)
