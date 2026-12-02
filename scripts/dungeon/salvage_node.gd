class_name SalvageNode
extends Node3D
## A pile of salvage in the dungeon (M09): beams, rope, nails or coral blocks. Taking it adds the
## material to the inventory (as far as the stack allows), pops "+N <item>", and empties the pile
## until next in-game week (WorldState.take_salvage). Set node_id, item, amount, scene_key first.

signal picked(item: String, taken: int)

@export var node_id: StringName
@export var item: String = "old_timber"
@export var amount: int = 2
var scene_key: String = ""
var _pile: Node3D
var _prompt: Interactable


func _ready() -> void:
	refresh()
	# A new week (or a loaded/rewound save) can refill or empty the pile while the section is open.
	EventBus.day_advanced.connect(_on_day_advanced)
	EventBus.state_loaded.connect(refresh)


func _on_day_advanced(_day: int) -> void:
	refresh()


## Shows the pile and its prompt exactly when the saved state says it's there (idempotent).
func refresh() -> void:
	var avail: bool = is_available()
	if avail and _prompt == null:
		_build()
	elif not avail and _prompt != null:
		_clear()


func _clear() -> void:
	for n: Node in [_pile, _prompt]:
		if n and is_instance_valid(n):
			remove_child(n)
			n.queue_free()
	_pile = null
	_prompt = null


func _build() -> void:
	_pile = Node3D.new()
	_pile.name = "Pile"
	add_child(_pile)
	_build_pile()
	_prompt = Interactable.new()
	_prompt.name = "Take"
	_prompt.position = Vector3(0, 0.9, 0)
	var cs := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	cs.shape = sphere
	_prompt.add_child(cs)
	_prompt.prompt_text = "Salvage %s" % Items.display_name(item)
	add_child(_prompt)
	_prompt.interacted.connect(func(_by: Node) -> void: take())


func is_available() -> bool:
	return WorldState.salvage_available(scene_key, node_id, Calendar.day())


## Takes the pile. Returns how many went into the bag (0 if it's empty or the bag is full).
func take() -> int:
	if not is_available():
		return 0
	var taken: int = Inventory.add(item, amount)
	if taken == 0:
		_say("You can't carry any more %s." % Items.display_name(item))
		return 0
	WorldState.take_salvage(scene_key, node_id, Calendar.day())
	FloatingText.pop(get_parent(), global_position + Vector3(0, 1.4, 0), "+%d %s" % [taken, Items.display_name(item)])
	if taken < amount:
		_say("Your bag is full: %d %s left behind." % [amount - taken, Items.display_name(item)])
	_clear()
	picked.emit(item, taken)
	return taken


func _say(text: String) -> void:
	var n: Node = get_parent()
	while n and not (n is DungeonField):
		n = n.get_parent()
	if n:
		(n as DungeonField).show_message(text)


## Placeholder look per material (grey-box): stacked planks, a rope coil, a nail box, coral blocks.
func _build_pile() -> void:
	var color: int = Items.def(item).icon_color if Items.exists(item) else 0
	match item:
		"old_timber":
			for i in 3:
				DungeonKit.box(_pile, "Plank", Vector3(0, 0.1 + i * 0.16, 0), Vector3(1.6, 0.14, 0.3 + 0.05 * i),
					color, false, true)
		"rope":
			for i in 3:
				DungeonKit.box(_pile, "Coil", Vector3(0, 0.08 + i * 0.12, 0), Vector3(0.7 - i * 0.12, 0.1, 0.7 - i * 0.12),
					color, false, true)
		"iron_nails":
			DungeonKit.box(_pile, "NailBox", Vector3(0, 0.2, 0), Vector3(0.6, 0.4, 0.45), 1, false, true)
			DungeonKit.box(_pile, "Nails", Vector3(0, 0.42, 0), Vector3(0.5, 0.05, 0.35), color, false, false)
		_:
			for i in 3:
				DungeonKit.box(_pile, "Block", Vector3(-0.35 + i * 0.35, 0.18, 0.1 * (i % 2)), Vector3(0.4, 0.36, 0.3),
					color, false, true)
