class_name SafeRoom
extends PocketRoom
## The safe room (M08 playtest: "you go to a wall and it creates a full safe room, a whole separate
## room"): the camp (SafeSpot: short rest, save, the way home), the party board and the way out.

var camp: SafeSpot
var party_menu: PartyMenu


func _init() -> void:
	title = "Safe room"
	floor_color = 7
	wall_color = 6
	slot = 0


func _furnish() -> void:
	# Rugs and cushions: the warm, lived-in look of a majlis corner (never withered).
	_prop("RugRed", Vector3(-2.5, 0.02, -1.5), Vector3(3.0, 0.04, 2.2), 9, false)
	_prop("RugBlue", Vector3(2.5, 0.02, -1.5), Vector3(2.2, 0.04, 2.2), 4, false)
	for x in [-3.6, -1.4]:
		_prop("Cushion", Vector3(x, 0.2, -3.2), Vector3(1.0, 0.35, 0.7), 9)
	_prop("Board", Vector3(2.5, 1.0, -3.8), Vector3(1.2, 1.4, 0.12), 1)
	camp = SafeSpot.new()
	camp.name = "Camp"
	camp.title = "Safe room"
	camp.position = Vector3(-2.5, 0, -1.5)
	add_child(camp)
	party_menu = PartyMenu.new()
	party_menu.name = "PartyMenu"
	add_child(party_menu)
	_interactable("PartyBoard", Vector3(2.5, 0, -1.5), "Change the party", func(_by: Node) -> void: party_menu.open())
