class_name Interactable
extends Area3D
## Something Humaid can interact with. Shows a "[E] prompt" label while focused.
## Lives on physics layer 3 ("interactables"); the player's InteractionArea detects it.

signal interacted(by: Node)

const LAYER_INTERACTABLE: int = 1 << 2

@export var prompt_text: String = "Inspect":
	set(v):
		prompt_text = v
		_refresh_label()

var _focused: bool = false
var _label: Label3D


func _ready() -> void:
	collision_layer = LAYER_INTERACTABLE
	collision_mask = 0
	monitoring = false
	_label = get_node_or_null("Label3D") as Label3D
	if _label == null:
		_label = Label3D.new()
		_label.name = "Label3D"
		_label.position = Vector3(0.0, 1.4, 0.0)
		add_child(_label)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.fixed_size = true
	_label.no_depth_test = true
	_label.pixel_size = 0.0008
	_label.outline_size = 12
	_label.visible = _focused
	_refresh_label()


func set_focused(on: bool) -> void:
	_focused = on
	if _label:
		_label.visible = on


func is_focused() -> bool:
	return _focused


func interact(by: Node) -> void:
	interacted.emit(by)


func _refresh_label() -> void:
	if _label:
		_label.text = "[E] " + prompt_text
