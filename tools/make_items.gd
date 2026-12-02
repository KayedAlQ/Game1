extends SceneTree
## Writes data/items/*.tres. Usage: godot --headless --path . -s tools/make_items.gd

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://data/items")
	# id, name, category, era, stack, palette colour, description
	var rows: Array = [
		["coral_stone", "coral stone", &"material", 1, 99, 11, "Pale blocks from the old houses. Light, easy to cut."],
		["old_timber", "old timber", &"material", 1, 99, 1, "Beams and planks from the town of a generation ago."],
		["rope", "rope", &"material", 1, 99, 5, "Palm-fibre rope, still strong."],
		["iron_nails", "iron nails", &"material", 1, 99, 10, "A handful of hand-forged nails, a little rusty."],
		["date_cake", "date cake", &"consumable", 0, 9, 7, "Sticky, sweet. Restores 30 HP in battle."],
	]
	var failed: bool = false
	for r: Array in rows:
		var d := ItemDef.new()
		d.id = StringName(r[0])
		d.display_name = r[1]
		d.category = r[2]
		d.era = r[3]
		d.stack_max = r[4]
		d.icon_color = r[5]
		d.description = r[6]
		var err: Error = ResourceSaver.save(d, "res://data/items/%s.tres" % r[0])
		if err != OK:
			push_error("make_items: %s (%s)" % [r[0], error_string(err)])
			failed = true
			break
	print("ITEMS %s" % ("FAILED" if failed else "OK"))
	quit(1 if failed else 0)
