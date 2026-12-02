class_name StoreRoom
extends PocketRoom
## Storeroom (blueprint from the loft): stash materials safely; take them back any time.


func _init() -> void:
	title = "Storeroom"
	floor_color = 0
	wall_color = 7
	slot = 4


func _furnish() -> void:
	for x in [-5.0, 5.0]:
		_prop("Shelves", Vector3(x, 1.2, -3), Vector3(1.0, 2.4, 6), 1)
	_prop("Crates", Vector3(0, 0.4, -5.5), Vector3(3, 0.8, 1.2), 0)
	_interactable("StoreAll", Vector3(-2.0, 0, -3.5), "Store all materials", func(_by: Node) -> void:
		_say("Stored %d." % Storage.store_all()))
	_interactable("TakeAll", Vector3(2.0, 0, -3.5), "Take everything", func(_by: Node) -> void:
		_say("Took %d." % Storage.take_all()))


func _say(text: String) -> void:
	var field := get_parent() as DungeonField
	if field:
		field.show_message(text)
