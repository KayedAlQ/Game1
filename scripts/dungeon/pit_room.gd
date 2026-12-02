class_name PitRoom
extends PocketRoom
## Monster pit (blueprint from the crawler nest): ring the bell to start a fight whenever you like
## (XP and materials); the chest refills once a day.

signal fight_requested

const CHEST: Dictionary = {"old_timber": 2, "iron_nails": 1, "coral_stone": 1}


func _init() -> void:
	title = "Monster pit"
	floor_color = 10
	wall_color = 7
	slot = 1


func _furnish() -> void:
	_prop("Ring", Vector3(0, 0.03, -1.0), Vector3(6, 0.06, 6), 10, false)
	_prop("Bell", Vector3(-4.5, 2.0, -4.5), Vector3(0.5, 0.6, 0.5), 5)
	_prop("Post", Vector3(-4.5, 1.0, -4.5), Vector3(0.15, 2.0, 0.15), 1)
	_prop("Chest", Vector3(4.5, 0.35, -4.5), Vector3(1.0, 0.7, 0.7), 1)
	_interactable("BellRing", Vector3(-4.5, 0, -3.6), "Ring the bell (start a fight)", func(_by: Node) -> void: ring())
	_interactable("PitChest", Vector3(4.5, 0, -3.6), "Open the chest", func(_by: Node) -> void: open_chest())


func ring() -> void:
	fight_requested.emit()


## Returns what was given ({} if already opened today).
func open_chest() -> Dictionary:
	if _use_today("pit_chest"):
		_say("Empty. It fills again by tomorrow.")
		return {}
	for id: String in CHEST:
		Inventory.add(id, int(CHEST[id]))
	_say("Inside: %s." % BuildRules.cost_text(CHEST))
	return CHEST


func _say(text: String) -> void:
	var field := get_parent() as DungeonField
	if field:
		field.show_message(text)
