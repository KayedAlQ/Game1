extends SceneTree
## Writes the Well quarter's people and checklist (M12): data/residents/*.tres, data/checklist/*.tres,
## data/balance/seal.tres, data/balance/bonds.tres (M13), data/town/blueprints/fereej_al_bir.tres.
## Usage: godot --headless --path . -s tools/make_residents.gd
## Names, crafts and wishes are Claude's drafts (Kayed 2026-12-03 "M12 setup"), written under the
## cultural-care rules: Gulf names, real local crafts, full people. Kayed reviews them in playtest.

const RESIDENTS: Array = [
	# id, name, household, stage, home type, work type, craft line, about, likes, favoured, arrives, start home, start job
	["juma", "Ustad Juma", "juma", &"adult", &"home", &"builder", "a mason",
		"A quiet widower who kept repairing his neighbours' homes after the Withering, for nothing.", [&"workshop"], false, &"day1", &"fb_plot_2", &"builder"],
	["rashid", "Rashid", "juma", &"adult", &"home", &"garden", "tends the date palms",
		"Ustad Juma's son. Talks to his palms more than to people.", [&"garden"], false, &"day1", &"fb_plot_2", &""],
	["noura", "Noura", "juma", &"adult", &"home", &"shop", "weaves palm-frond baskets",
		"Rashid's wife. Sells her baskets from the doorstep for now.", [&"shop"], false, &"day1", &"fb_plot_2", &""],
	["saeed", "Saeed", "juma", &"adult", &"home", &"workshop", "carries stone for Ustad Juma",
		"Juma's nephew. Wants a trade of his own.", [&"workshop"], false, &"day1", &"fb_plot_2", &""],
	["mariam", "Mariam", "juma", &"child", &"home", &"", "Rashid and Noura's daughter",
		"Eight years old; knows every cat in the quarter by name.", [&"garden"], false, &"day1", &"fb_plot_2", &""],
	["salem", "Salem", "salem", &"adult", &"home", &"workshop", "mends fishing nets",
		"A fisherman whose boat is gone; his hands still remember the knots.", [&"workshop"], true, &"day1", &"fb_plot_1", &""],
	["fatima", "Fatima", "salem", &"adult", &"home", &"shop", "bakes bread",
		"Salem's wife. Her oven is the first warm thing in the quarter each morning.", [&"shop", &"water"], true, &"day1", &"fb_plot_1", &""],
	["hilal", "Hilal", "salem", &"adult", &"home", &"garden", "carries water from the Well",
		"Salem and Fatima's son. Would rather grow things than carry jars.", [&"garden"], true, &"day1", &"fb_plot_1", &""],
	["hamdan", "Hamdan", "hamdan", &"adult", &"elder_home", &"falaj_keeper", "knows the old falaj shares",
		"Keeps the water shares as his family always has.", [&"garden"], false, &"day1", &"fb_plot_8", &"falaj_keeper"],
	["shamsa", "Shamsa", "hamdan", &"elder", &"elder_home", &"", "Hamdan's wife",
		"Remembers every family's story, and tells them if you sit long enough.", [&"garden"], false, &"day1", &"fb_plot_8", &""],
	["khalfan", "Khalfan", "khalfan", &"adult", &"home", &"workshop", "a potter",
		"Found below the Well, sheltering in the ruins. Wants clay under his hands again.", [&"workshop"], false, &"rescued", &"", &""],
	# Still lost below the Well: they come home in later chapters.
	["mubarak", "Mubarak", "mubarak", &"adult", &"home", &"workshop", "builds boats",
		"Kept a dhow's ribs in his head through everything.", [&"water"], false, &"rescued", &"", &""],
	["sheikha", "Sheikha", "sheikha", &"adult", &"home", &"shop", "embroiders talli braid",
		"Her braid trims half the quarter's sleeves, from memory.", [&"shop"], false, &"rescued", &"", &""],
	["sultan", "Sultan", "sultan", &"adult", &"home", &"garden", "farms dates",
		"Knows which palm gives the sweetest khalas.", [&"garden"], false, &"rescued", &"", &""],
	["latifa", "Latifa", "latifa", &"adult", &"home", &"shop", "sells spices",
		"Can tell you where any spice came from by its smell.", [&"shop"], false, &"rescued", &"", &""],
	["alia", "Alia", "latifa", &"child", &"home", &"", "Latifa's daughter",
		"Counts everything: steps, stars, palm trees.", [&"garden"], false, &"rescued", &"", &""],
	["khamis", "Khamis", "khamis", &"adult", &"home", &"workshop", "a blacksmith",
		"Lost his forge, never his temper.", [&"workshop"], false, &"rescued", &"", &""],
	["ahmad", "Ahmad", "ahmad", &"adult", &"home", &"shop", "sells the morning's catch",
		"Up before the gulls; first to the sea and back.", [&"water"], false, &"rescued", &"", &""],
]

const CHECKLIST: Array = [
	# id, kind, text, condition, params, resident, step, reward building, reveal flag
	["wish_juma_0", &"wish", "A workshop on the street, so the quarter has work again.", &"built_count", {"category": "workshop", "n": 1}, &"juma", 0, &"", &""],
	["wish_juma_1", &"wish", "His wind-tower house watered.", &"home_watered", {}, &"juma", 1, &"", &""],
	["wish_rashid_0", &"wish", "Work in a garden.", &"job_category", {"category": "garden"}, &"rashid", 0, &"", &""],
	["wish_rashid_1", &"wish", "A date garden with an arish shade.", &"built_building", {"building": "garden_dates"}, &"rashid", 1, &"", &""],
	["wish_noura_0", &"wish", "A corner shop to sell her baskets.", &"job_category", {"category": "shop"}, &"noura", 0, &"", &""],
	["wish_saeed_0", &"wish", "A trade of his own.", &"has_job", {}, &"saeed", 0, &"", &""],
	["wish_mariam_0", &"wish", "A garden next door to play in.", &"home_near", {"category": "garden"}, &"mariam", 0, &"", &""],
	["wish_salem_0", &"wish", "A workshop to mend nets in.", &"job_category", {"category": "workshop"}, &"salem", 0, &"", &""],
	["wish_fatima_0", &"wish", "Water at her door for the bread.", &"home_watered", {}, &"fatima", 0, &"", &""],
	["wish_fatima_1", &"wish", "A shop to sell her bread.", &"job_category", {"category": "shop"}, &"fatima", 1, &"", &""],
	["wish_hilal_0", &"wish", "To grow things instead of carrying jars.", &"job_category", {"category": "garden"}, &"hilal", 0, &"", &""],
	["wish_hamdan_0", &"wish", "Water reaching his own door.", &"home_watered", {}, &"hamdan", 0, &"", &""],
	["wish_hamdan_1", &"wish", "A garden fed by the falaj.", &"watered_count", {"category": "garden", "n": 1}, &"hamdan", 1, &"", &""],
	["wish_shamsa_0", &"wish", "To tell the quarter's stories again.", &"role", {"role": "storyteller"}, &"shamsa", 0, &"", &""],
	["wish_khalfan_0", &"wish", "A home near a workshop.", &"home_near", {"category": "workshop"}, &"khalfan", 0, &"", &""],
	["wish_khalfan_1", &"wish", "Clay under his hands again: work at a workshop.", &"job_category", {"category": "workshop"}, &"khalfan", 1, &"", &""],
	["need_homes_watered", &"need", "Every home in the quarter watered.", &"all_homes_watered", {}, &"", 0, &"", &""],
	["need_nobody_waiting", &"need", "No one waiting for a home.", &"nobody_unhoused", {}, &"", 0, &"", &""],
	["need_work", &"need", "Everyone who can work has work.", &"nobody_jobless", {}, &"", 0, &"", &""],
	["story_khalfan", &"story", "Bring Khalfan the potter home.", &"person_home", {"person": "khalfan"}, &"", 0, &"", &""],
	# M13 (majlis-bonds.md R2.3, Kayed 2026-12-03): rebuilding the majlis is a story goal.
	["story_majlis", &"story", "Rebuild the quarter's majlis.", &"built_building", {"building": "majlis"}, &"", 0, &"", &""],
	["hidden_palms", &"hidden", "An old drawing of the street shows date palms on both sides: two gardens in the quarter.", &"built_count", {"category": "garden", "n": 2}, &"", 0, &"arish_seat", &"found_old_drawing_palms"],
]


func _initialize() -> void:
	var failed: bool = false
	for dir: String in ["res://data/residents", "res://data/checklist", "res://data/balance", "res://data/town/blueprints"]:
		DirAccess.make_dir_recursive_absolute(dir)
	for r: Array in RESIDENTS:
		var d := ResidentDef.new()
		d.id = StringName(r[0])
		d.display_name = r[1]
		d.household = StringName(r[2])
		d.life_stage = r[3]
		d.home_type = r[4]
		d.work_type = r[5]
		d.craft_line = r[6]
		d.about = r[7]
		var likes: Array[StringName] = []
		for l: StringName in r[8]:
			likes.append(l)
		d.likes = likes
		d.favoured = r[9]
		d.arrives = r[10]
		d.person_id = StringName(r[0]) if r[10] == &"rescued" else &""
		d.start_home = r[11]
		d.start_job = r[12]
		failed = failed or not _save(d, "res://data/residents/%s.tres" % r[0])
	for r: Array in CHECKLIST:
		var c := ChecklistItemDef.new()
		c.id = StringName(r[0])
		c.kind = r[1]
		c.text = r[2]
		c.condition = r[3]
		c.params = r[4]
		c.resident_id = r[5]
		c.step = r[6]
		c.reward_building = r[7]
		c.reveal_flag = r[8]
		failed = failed or not _save(c, "res://data/checklist/%s.tres" % r[0])
	failed = failed or not _save(SealBalance.new(), "res://data/balance/seal.tres")
	failed = failed or not _save(BondBalance.new(), "res://data/balance/bonds.tres") # M13
	var bp := BlueprintDef.new()
	bp.district_id = &"fereej_al_bir"
	bp.buildings = {"fb_plot_1": "house_coral", "fb_plot_2": "house_barjeel", "fb_plot_3": "house_coral",
		"fb_plot_4": "house_barjeel", "fb_plot_5": "workshop", "fb_plot_6": "dukkan", "fb_plot_7": "garden_dates",
		"fb_plot_8": "elder_house"}
	var channel: Array[Vector2i] = []
	for j in range(37, 5, -1): # straight down the street from the falaj head into the Well
		channel.append(Vector2i(7, j))
	bp.channel = channel
	bp.homes = {"salem": "fb_plot_4", "fatima": "fb_plot_4", "hilal": "fb_plot_4"} # his chosen household, in the big house
	failed = failed or not _save(bp, "res://data/town/blueprints/fereej_al_bir.tres")
	print("RESIDENTS %s" % ("FAILED" if failed else "OK"))
	quit(1 if failed else 0)


func _save(res: Resource, path: String) -> bool:
	var err: Error = ResourceSaver.save(res, path)
	if err != OK:
		push_error("make_residents: %s (%s)" % [path, error_string(err)])
	return err == OK
