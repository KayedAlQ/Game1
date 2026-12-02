extends SceneTree
## Writes data/buildables/*.tres. Usage: godot --headless --path . -s tools/make_buildables.gd

func _initialize() -> void:
	var defs: Array = [
		["ladder", "Ladder", "Build", "a ladder", {"old_timber": 2, "rope": 1}, "The ladder holds. A way back up."],
		["rope_bridge", "Rope bridge", "Build", "a rope bridge", {"old_timber": 3, "rope": 2}, "The bridge sways, but it holds."],
		["brace", "Brace", "Brace", "the rubble", {"old_timber": 2, "iron_nails": 2}, "Braced. The way through is open."],
		["pit_room", "Monster pit", "Build", "a monster pit", {"old_timber": 3, "iron_nails": 2}, "A pit behind a door. Ring the bell when you want a fight."],
		["shelter_room", "Shelter", "Build", "a shelter", {"old_timber": 2, "rope": 1, "coral_stone": 1}, "A quiet shelter. Anyone lost down here can wait in safety."],
		["maqha_room", "Coffee house", "Build", "a coffee house", {"coral_stone": 2, "old_timber": 2}, "A little coffee house, like the old one. The dallah is warming already."],
		["store_room", "Storeroom", "Build", "a storeroom", {"old_timber": 3, "iron_nails": 1}, "Shelves and crates. What you leave here stays safe."],
		["safe_room", "Safe room", "Build", "a safe room door", {"coral_stone": 3, "old_timber": 2}, "A door in the wall, and behind it a quiet room. Rest, save and change the party there."],
	]
	var failed: bool = false
	for d: Array in defs:
		var b := BuildableDef.new()
		b.id = StringName(d[0])
		b.display_name = d[1]
		b.verb = d[2]
		b.object_text = d[3]
		b.cost = d[4]
		b.done_text = d[5]
		var err: Error = ResourceSaver.save(b, "res://data/buildables/%s.tres" % d[0])
		if err != OK:
			push_error("make_buildables: %s (%s)" % [d[0], error_string(err)])
			failed = true
			break
	print("BUILDABLES %s" % ("FAILED" if failed else "OK"))
	quit(1 if failed else 0)
