class_name MaqhaRoom
extends PocketRoom
## Coffee house (blueprint from the old coffee house): a warm room in the style of the town a
## generation ago. Once a day a cup of coffee restores a share of everyone's Grit.

const GRIT_SHARE: float = 0.3


func _init() -> void:
	title = "Coffee house"
	floor_color = 1
	wall_color = 11
	slot = 3


func _furnish() -> void:
	for z in [-5.5, 5.0]:
		_prop("Bench", Vector3(0, 0.25, z), Vector3(10, 0.5, 0.9), 1)
	_prop("Brazier", Vector3(0, 0.3, -1.5), Vector3(0.9, 0.6, 0.9), 10)
	_prop("Dallah", Vector3(0, 0.8, -1.5), Vector3(0.3, 0.4, 0.3), 5)
	_prop("Rug", Vector3(0, 0.02, -1.5), Vector3(5, 0.04, 3.5), 9, false)
	_interactable("Coffee", Vector3(0, 0, -0.3), "Pour a cup of coffee", func(_by: Node) -> void: pour())


## True if it helped (once per day).
func pour() -> bool:
	var field := get_parent() as DungeonField
	if _use_today("maqha_coffee"):
		if field:
			field.show_message("The pot's empty. Tomorrow.")
		return false
	for c: CharacterDef in PartyVitals.party():
		PartyVitals.set_grit(c, PartyVitals.grit(c) + ceili(c.max_grit * GRIT_SHARE))
	if field:
		field.show_message("Bitter, cardamom, hot. Everyone's Grit comes back a little.")
	return true
