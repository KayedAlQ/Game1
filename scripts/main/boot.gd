extends Control
## Dev boot screen: title, version, and links to test scenes.

const PERF_SCENE: String = "res://scenes/main/perf_baseline.tscn"

@onready var _title: Label = %Title
@onready var _perf_button: Button = %PerfButton


func _ready() -> void:
	var version: String = str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	_title.text = "The Echoes Beneath — dev build %s" % version
	_perf_button.pressed.connect(_on_perf_pressed)
	_perf_button.grab_focus()


func _on_perf_pressed() -> void:
	SceneRouter.go_to(PERF_SCENE)
