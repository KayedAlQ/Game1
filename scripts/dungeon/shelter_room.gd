class_name ShelterRoom
extends PocketRoom
## Shelter (blueprint from the potter's room): lost people you find wait here safely; they come
## home with you the next time you go back to town (People.bring_home_sheltered).


func _init() -> void:
	title = "Shelter"
	floor_color = 11
	wall_color = 0
	slot = 2


func _furnish() -> void:
	for i in 3:
		_prop("Bedroll", Vector3(-4 + i * 4, 0.1, -4.0), Vector3(1.4, 0.2, 2.4), 9, false)
	_prop("WaterJar", Vector3(5.5, 0.35, 0), Vector3(0.6, 0.7, 0.6), 1)
	refresh_people()


## Shows everyone currently sheltering (call after People changes).
func refresh_people() -> void:
	for c in get_children():
		if String(c.name).begins_with("Guest_"):
			c.queue_free()
	var i: int = 0
	for id: String in People.sheltered():
		var guest := Node3D.new()
		guest.name = "Guest_" + id
		guest.position = Vector3(-4 + i * 4, 0, -2.4)
		add_child(guest)
		var body := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.6, 1.5, 0.45)
		body.mesh = bm
		body.position = Vector3(0, 0.75, 0)
		guest.add_child(body)
		ToonMaterial.apply(body, DungeonKit.PALETTE, 6, true, &"rest")
		var it := _interactable("Talk_" + id, guest.position, "Talk", func(_by: Node) -> void:
			var field := get_parent() as DungeonField
			if field:
				field.show_message("%s: I'm safe here. Take me home when you go up." % People.NAMES[id].get_slice(" ", 0)))
		it.name = "Talk_" + id
		i += 1


func guests() -> Array[String]:
	return People.sheltered()
