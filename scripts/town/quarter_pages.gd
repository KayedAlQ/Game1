class_name QuarterPages
extends RefCounted
## The Well quarter's board and the people in it (M12, design/gdd/residents-seal.md R9): the district
## view (seal word + number, water, people, the checklist) and each resident's page (home, work, a
## light role, their current wish). Drawn on the town's TownMenu; every action goes through
## ResidentRules on GameState.data, then `on_change` (the town re-checks the checklist and redraws).

const D: String = "fereej_al_bir"

var menu: TownMenu
var on_change: Callable ## () -> void


func _init(town_menu: TownMenu, changed: Callable) -> void:
	menu = town_menu
	on_change = changed


# --- the district view ------------------------------------------------------------------------------

func open_board() -> void:
	menu.set_status("")
	district_page()


func district_page() -> void:
	var st: Dictionary = GameState.data
	var s: Dictionary = SealRules.compute(st, D)
	var lines: PackedStringArray = []
	lines.append("Seal: %s — %d" % [s["word"], s["number"]])
	lines.append("Water: %d of %d buildings that need water are watered." % [s["watered"], s["needing"]])
	lines.append("People: %d living here · %d with a home · %d looking for work." % [s["present"], s["housed"], s["jobless"]])
	var waiting: PackedStringArray = []
	for id: String in ResidentRules.unhoused(st):
		waiting.append(ResidentData.name_of(id))
	if not waiting.is_empty():
		lines.append("Waiting for a home: " + ", ".join(waiting) + ".")
	var lw: PackedStringArray = []
	for id: String in ResidentRules.jobless(st):
		lw.append(ResidentData.name_of(id))
	if not lw.is_empty():
		lines.append("Looking for work: " + ", ".join(lw) + ".")
	menu.show_page("Fereej al-Bir — the Well quarter", "\n".join(lines), [
		{"text": "The checklist…", "cb": checklist_page},
		{"text": "People…", "cb": people_page},
		{"text": "Leave", "cb": menu.close},
	])


func checklist_page() -> void:
	menu.show_page("The quarter's checklist", "\n".join(checklist_lines(GameState.data)), [
		{"text": "Back", "cb": district_page},
	])


## One line per item: story, needs, wishes (with names), hidden (?????). [x] ticked, [ ] not yet,
## [lost] ticked once but not now (fix it to win it back).
static func checklist_lines(st: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	var ctx: Dictionary = ChecklistRules.context(st, D)
	for kind: Array in [[&"story", "Story"], [&"need", "The quarter needs"], [&"wish", "Wishes"], [&"hidden", "Hidden"]]:
		var rows: PackedStringArray = []
		for it: ChecklistItemDef in ResidentData.items(D):
			if it.kind != kind[0] or not ChecklistRules.appeared(st, it):
				continue
			var ticked: bool = ChecklistRules._ticked(st, it, ctx)
			var done_once: bool = st["town"]["checklist_done"].has(String(it.id))
			var mark: String = "[x]" if ticked else ("[lost]" if done_once else "[  ]")
			var who: String = (ResidentData.name_of(String(it.resident_id)) + ": ") if it.kind == &"wish" else ""
			rows.append("%s %s%s" % [mark, who, ChecklistRules.display_text(st, it)])
		if not rows.is_empty():
			out.append(kind[1] + ":")
			out.append_array(rows)
	return out


# --- people ------------------------------------------------------------------------------------------

func people_page() -> void:
	var st: Dictionary = GameState.data
	var items: Array = []
	for id: String in ResidentRules.present(st):
		var home: String = ResidentRules.home_of(st, id)
		var where: String = TownRules.building_name(TownRules.built_on(st, home)) if home != "" else "no home yet"
		items.append({"text": "%s — %s · %s" % [ResidentData.name_of(id), where, ResidentRules.doing(st, id)],
			"cb": func() -> void: resident_page(id, false)})
	items.append({"text": "Back", "cb": district_page})
	menu.show_page("People of the Well quarter", "", items)


## A resident's page: from the board (`talking` false: Back goes to People) or by talking to them.
func resident_page(id: String, talking: bool) -> void:
	var st: Dictionary = GameState.data
	var r: ResidentDef = ResidentData.resident(id)
	var lines: PackedStringArray = [r.about]
	var home: String = ResidentRules.home_of(st, id)
	lines.append("Home: " + (TownRules.building_name(TownRules.built_on(st, home)) if home != "" else "none yet"))
	lines.append("Doing: " + ResidentRules.doing(st, id))
	var wish: String = ChecklistRules.active_wish(st, id)
	if wish != "":
		var it: ChecklistItemDef = ResidentData.item(wish)
		var ticked: bool = ChecklistRules.is_ticked(st, wish)
		lines.append("Wishes for: %s%s" % [it.text, " (done)" if ticked else ""])
	var bond: int = int(st["bonds"].get(id, 0))
	if bond > 0:
		lines.append("Bond: %d" % bond)
	var items: Array = []
	items.append({"text": "Choose a home…", "cb": func() -> void: _home_page(id, talking)})
	if ResidentRules.needs_job(r) and not String(r.work_type) in ResidentRules.LEAD_JOBS:
		items.append({"text": "Choose work…", "cb": func() -> void: _job_page(id, talking)})
	elif r.life_stage != &"adult":
		items.append({"text": "Choose a light role…", "cb": func() -> void: _role_page(id, talking)})
	items.append({"text": "Back" if not talking else "Leave", "cb": people_page if not talking else menu.close})
	menu.show_page(r.display_name + " — " + r.craft_line, "\n".join(lines), items)


func _home_page(id: String, talking: bool) -> void:
	var st: Dictionary = GameState.data
	var items: Array = []
	for plot: String in TownData.plot_ids():
		var b: String = TownRules.built_on(st, plot)
		var def: BuildingDef = TownData.building(b) if b != "" else null
		if def == null or not def.category in ResidentRules.HOME_CATEGORIES:
			continue
		var n: int = ResidentRules.occupants(st, plot).size()
		var here: bool = ResidentRules.home_of(st, id) == plot
		var suits: bool = def.category == ResidentData.resident(id).home_type
		items.append({"text": "%s — %d of %d%s%s" % [def.display_name, n, def.housing_slots, " · suits them" if suits else "",
			" (lives here)" if here else ""], "disabled": here or n >= def.housing_slots,
			"cb": func() -> void: _do(ResidentRules.set_home(st, id, plot), "%s moves in." % ResidentData.name_of(id), id, talking)})
	if ResidentRules.home_of(st, id) != "":
		items.append({"text": "Move out (no home)", "cb": func() -> void:
			_do(ResidentRules.set_home(st, id, ""), "%s has no home now." % ResidentData.name_of(id), id, talking)})
	items.append({"text": "Back", "cb": func() -> void: resident_page(id, talking)})
	menu.show_page("A home for " + ResidentData.name_of(id), "Only finished homes with room are offered.", items)


func _job_page(id: String, talking: bool) -> void:
	var st: Dictionary = GameState.data
	var items: Array = []
	for plot: String in TownData.plot_ids():
		var b: String = TownRules.built_on(st, plot)
		var def: BuildingDef = TownData.building(b) if b != "" else null
		if def == null or not def.category in ResidentRules.WORK_CATEGORIES or def.work_slots <= 0:
			continue
		var n: int = ResidentRules.workers(st, plot).size()
		var here: bool = ResidentRules.job_of(st, id) == plot
		var suits: bool = def.category == ResidentData.resident(id).work_type
		items.append({"text": "%s — %d of %d%s%s" % [def.display_name, n, def.work_slots, " · their trade" if suits else "",
			" (works here)" if here else ""], "disabled": here or n >= def.work_slots,
			"cb": func() -> void: _do(ResidentRules.set_job(st, id, plot), "%s starts work." % ResidentData.name_of(id), id, talking)})
	if ResidentRules.job_of(st, id) != "":
		items.append({"text": "Leave this work", "cb": func() -> void:
			_do(ResidentRules.set_job(st, id, ""), "%s has no work now." % ResidentData.name_of(id), id, talking)})
	items.append({"text": "Back", "cb": func() -> void: resident_page(id, talking)})
	menu.show_page("Work for " + ResidentData.name_of(id), "Build shops, workshops and gardens to make work.", items)


func _role_page(id: String, talking: bool) -> void:
	var st: Dictionary = GameState.data
	var r: ResidentDef = ResidentData.resident(id)
	var items: Array = []
	for role: String in ResidentRules.ROLES:
		if ResidentRules.ROLES[role] != r.life_stage:
			continue
		items.append({"text": "The quarter's %s" % role, "disabled": ResidentRules.role_of(st, id) == role,
			"cb": func() -> void: _do(ResidentRules.set_role(st, id, role), "%s is the quarter's %s." % [r.display_name, role], id, talking)})
	if ResidentRules.role_of(st, id) != "":
		items.append({"text": "No role", "cb": func() -> void: _do(ResidentRules.set_role(st, id, ""), "Done.", id, talking)})
	items.append({"text": "Back", "cb": func() -> void: resident_page(id, talking)})
	menu.show_page("A light role for " + r.display_name, "Optional. It needs no building and gives a small lift.", items)


func _do(why: String, done: String, id: String, talking: bool) -> void:
	if why == "" and on_change.is_valid():
		on_change.call()
	resident_page(id, talking)
	menu.set_status(why if why != "" else done)
