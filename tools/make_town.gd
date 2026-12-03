extends SceneTree
## Writes data/town/**.tres (M10): buildings, the Well quarter with its 8 plots, and the workers.
## Usage: godot --headless --path . -s tools/make_town.gd
## Numbers are Kayed's first guesses (design/gdd/town-district.md R4/R5, DECISIONS 2026-12-03);
## tuned in M14/M41.

const BUILDINGS: Array = [
	# id, name, category, size, cost, needs_water, housing, work
	["house_coral", "Coral-stone house", &"home", &"small", {"coral_stone": 4, "old_timber": 2}, true, 3, 0],
	["house_barjeel", "Wind-tower house", &"home", &"medium", {"coral_stone": 6, "old_timber": 3, "rope": 2}, true, 5, 0],
	["elder_house", "Elder's house with a courtyard", &"elder_home", &"medium", {"coral_stone": 6, "old_timber": 4, "iron_nails": 2}, true, 2, 0],
	["elder_house_large", "Elder's house with a majlis room", &"elder_home", &"large", {"coral_stone": 8, "old_timber": 5, "iron_nails": 2}, true, 3, 0],
	["dukkan", "Corner shop (dukkan)", &"shop", &"small", {"coral_stone": 2, "old_timber": 3, "rope": 1}, false, 0, 2],
	["workshop", "Workshop", &"workshop", &"medium", {"coral_stone": 3, "old_timber": 4, "iron_nails": 3}, true, 0, 3],
	["garden_small", "Kitchen garden", &"garden", &"small", {"old_timber": 2, "rope": 2}, true, 0, 2],
	["garden_dates", "Date garden with an arish shade", &"garden", &"large", {"old_timber": 4, "rope": 3, "iron_nails": 1}, true, 0, 4],
	# M12 checklist reward (the old drawing's hidden goal): a shaded place to sit. Locked until then.
	["arish_seat", "Shaded seat (arish)", &"garden", &"small", {"old_timber": 2, "rope": 2}, false, 0, 0, true],
	# M13 (majlis-bonds.md R2, Kayed 2026-12-03): the quarter's majlis, in ruins on its own fixed plot.
	# House-sized (medium: 8 work points), a modest cost (about one first delve), needs no water.
	["majlis", "Majlis", &"majlis", &"medium", {"coral_stone": 4, "old_timber": 3, "rope": 1}, false, 0, 0],
]

## The Well quarter runs north from the square along one street (x = 0); west lots face east (+X),
## east lots face west (-X). Lot centres sit beside the 6 m street.
const PLOTS: Array = [
	# id, size, categories, start building, lived in, people, position, facing
	["fb_plot_1", &"small", [&"home", &"shop"], &"house_coral", true, 3, Vector3(-7, 0, -16), PI * 0.5],
	["fb_plot_2", &"medium", [&"home", &"elder_home"], &"house_barjeel", true, 5, Vector3(-8, 0, -26), PI * 0.5],
	["fb_plot_3", &"small", [&"home", &"garden"], &"", false, 0, Vector3(-7, 0, -36), PI * 0.5],
	["fb_plot_4", &"medium", [&"home", &"workshop"], &"", false, 0, Vector3(-8, 0, -46), PI * 0.5],
	["fb_plot_5", &"medium", [&"workshop", &"elder_home"], &"", false, 0, Vector3(8, 0, -17), -PI * 0.5],
	["fb_plot_6", &"small", [&"garden", &"shop"], &"", false, 0, Vector3(7, 0, -27), -PI * 0.5],
	["fb_plot_7", &"large", [&"garden", &"elder_home"], &"", false, 0, Vector3(10, 0, -40), -PI * 0.5],
	["fb_plot_8", &"medium", [&"home", &"elder_home"], &"elder_house", true, 2, Vector3(8, 0, -53), -PI * 0.5],
	# M13: the majlis plot on the square, opposite Umm Saif's house, its door facing the Well. Fixed:
	# the majlis can be rebuilt/repaired but never replaced or removed (R2.5).
	["fb_majlis", &"medium", [&"majlis"], &"", false, 0, Vector3(20, 0, 2), -PI * 0.5, true],
]

## Falaj pieces (M11; falaj-routing.md F5/F7, Kayed 2026-12-03 "1 coral per 2 cells").
const PIECES: Array = [
	# id, name, cost, cells per cost, work points per cell
	["plain", "channel", {"coral_stone": 1}, 2, 1],
	["split", "split", {"coral_stone": 1, "old_timber": 1}, 1, 1],
	["gate", "sluice gate", {"old_timber": 1, "iron_nails": 1}, 1, 2],
	["cistern", "cistern", {"coral_stone": 3, "rope": 1}, 1, 4],
]

const WORKERS: Array = [
	# id, name, role, job line
	["juma", "Ustad Juma", &"builder", "the quarter's mason"],
	["hamdan", "Hamdan", &"falaj_keeper", "keeps the quarter's falaj"],
	# M12: the stand-in helper neighbours are now real residents (data/residents/).
]


func _initialize() -> void:
	var failed: bool = false
	for dir: String in ["res://data/town/buildings", "res://data/town/districts", "res://data/town/workers", "res://data/town/channel_pieces"]:
		DirAccess.make_dir_recursive_absolute(dir)
	for r: Array in BUILDINGS:
		var b := BuildingDef.new()
		b.id = StringName(r[0])
		b.display_name = r[1]
		b.category = r[2]
		b.size = r[3]
		b.cost = r[4]
		b.needs_water = r[5]
		b.housing_slots = r[6]
		b.work_slots = r[7]
		b.locked = r.size() > 8 and r[8]
		failed = failed or not _save(b, "res://data/town/buildings/%s.tres" % r[0])
	var d := DistrictDef.new()
	d.id = &"fereej_al_bir"
	d.display_name = "the Well quarter"
	d.local_name = "Fereej al-Bir"
	# Falaj grid (M11): 15 × 38 cells of 2 m over x -14..14, z 12..-62; the head at the north end of the
	# street, the Well in the square (0, 0); Hamdan's board beside the head.
	d.grid_origin = Vector3(-14, 0, 12)
	d.grid_size = Vector2i(15, 38)
	d.cell_size = 2.0
	var heads: Array[Vector2i] = [Vector2i(7, 37)]
	d.falaj_heads = heads
	d.well_cell = Vector2i(7, 6)
	d.head_capacity = 6
	d.board_position = Vector3(4.5, 0, -61)
	for r: Array in PLOTS:
		var p := PlotDef.new()
		p.id = StringName(r[0])
		p.district_id = d.id
		p.size = r[1]
		var cats: Array[StringName] = []
		for c: StringName in r[2]:
			cats.append(c)
		p.allowed_categories = cats
		p.start_building = r[3]
		p.start_lived_in = r[4]
		p.start_people = r[5]
		p.position = r[6]
		p.facing = r[7]
		p.fixed = r.size() > 8 and r[8]
		d.plots.append(p)
	failed = failed or not _save(d, "res://data/town/districts/fereej_al_bir.tres")
	for r: Array in PIECES:
		var c := ChannelPieceDef.new()
		c.id = StringName(r[0])
		c.display_name = r[1]
		c.cost = r[2]
		c.cells_per_cost = r[3]
		c.work_points = r[4]
		failed = failed or not _save(c, "res://data/town/channel_pieces/%s.tres" % r[0])
	for r: Array in WORKERS:
		var w := WorkerDef.new()
		w.id = StringName(r[0])
		w.display_name = r[1]
		w.role = r[2]
		w.job_line = r[3]
		failed = failed or not _save(w, "res://data/town/workers/%s.tres" % r[0])
	print("TOWN %s" % ("FAILED" if failed else "OK"))
	quit(1 if failed else 0)


func _save(res: Resource, path: String) -> bool:
	var err: Error = ResourceSaver.save(res, path)
	if err != OK:
		push_error("make_town: %s (%s)" % [path, error_string(err)])
	return err == OK
