class_name Interactable
extends Area3D
## Something Humaid can interact with. Shows a prompt label ("[E] Inspect" / "(A) Inspect", per
## the last-used device) while focused. Lives on physics layer 3 ("interactables").
## Line of sight is checked by the player toward interaction_point().

signal interacted(by: Node)

const LAYER_INTERACTABLE: int = 1 << 2

@export var prompt_text: String = "Inspect":
	set(v):
		prompt_text = v
		_refresh_label()

## Bodies that never block the line of sight to this prompt (its own speaker, its own chest...).
## M08 playtest: Khalfan's "Talk" point sat inside his body, so he could never be talked to.
var ignore_bodies: Array[CollisionObject3D] = []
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
	InputHints.device_changed.connect(func(_d: StringName) -> void: _refresh_label())
	_refresh_label()


func set_focused(on: bool) -> void:
	_focused = on
	if _label:
		_label.visible = on


func is_focused() -> bool:
	return _focused


func interact(by: Node) -> void:
	interacted.emit(by)


## World point the player must be able to see to interact (default: this node's origin).
func interaction_point() -> Vector3:
	return global_position


## RIDs excluded from the player's line-of-sight check.
func los_exclude() -> Array[RID]:
	var out: Array[RID] = []
	for b in ignore_bodies:
		if is_instance_valid(b):
			out.append(b.get_rid())
	return out


func prompt_label() -> Label3D:
	return _label


func _refresh_label() -> void:
	if _label:
		_label.text = InputHints.hint(&"interact") + " " + prompt_text
