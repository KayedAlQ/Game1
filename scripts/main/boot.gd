extends Control
## Dev boot screen: title, version, and links to test scenes.

const PERF_SCENE: String = "res://scenes/main/perf_baseline.tscn"
const SHADER_LAB_SCENE: String = "res://scenes/main/shader_lab.tscn"
const BATTLE_SCENE: String = "res://scenes/battle/practice_battle.tscn" ## practice: keeps Retry
const DUNGEON_SCENE: String = "res://scenes/dungeon/test_room.tscn"
const COURTYARD_SCENE: String = "res://scenes/main/courtyard_test.tscn"
const CALENDAR_SCENE: String = "res://scenes/main/calendar_test.tscn"
const LAYER1_SCENE: String = "res://scenes/dungeon/layer_1/section_a.tscn"

@onready var _title: Label = %Title
@onready var _perf_button: Button = %PerfButton
@onready var _shader_lab_button: Button = %ShaderLabButton
@onready var _courtyard_button: Button = %CourtyardButton
@onready var _dungeon_button: Button = %DungeonButton
@onready var _battle_button: Button = %BattleButton
@onready var _calendar_button: Button = %CalendarButton
@onready var _layer1_button: Button = %Layer1Button


func _ready() -> void:
	var version: String = str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	_title.text = "The Echoes Beneath — dev build %s" % version
	_perf_button.pressed.connect(_on_perf_pressed)
	_shader_lab_button.pressed.connect(func() -> void: SceneRouter.go_to(SHADER_LAB_SCENE))
	_courtyard_button.pressed.connect(func() -> void: SceneRouter.go_to(COURTYARD_SCENE))
	_dungeon_button.pressed.connect(func() -> void: SceneRouter.go_to(DUNGEON_SCENE))
	_battle_button.pressed.connect(func() -> void: SceneRouter.go_to(BATTLE_SCENE))
	_calendar_button.pressed.connect(func() -> void: SceneRouter.go_to(CALENDAR_SCENE))
	_layer1_button.pressed.connect(func() -> void: SceneRouter.go_to(LAYER1_SCENE))
	_courtyard_button.grab_focus()


func _on_perf_pressed() -> void:
	SceneRouter.go_to(PERF_SCENE)
