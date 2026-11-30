extends Control
## Dev boot screen: title, version, and links to test scenes.

const PERF_SCENE: String = "res://scenes/main/perf_baseline.tscn"


func _ready() -> void:
	var version: String = str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	%Title.text = "The Echoes Beneath — dev build %s" % version
	%PerfButton.pressed.connect(func() -> void: SceneRouter.go_to(PERF_SCENE))
	%PerfButton.grab_focus()
