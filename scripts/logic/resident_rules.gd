class_name ResidentRules
extends RefCounted
## Residents, homes, jobs and light roles (M12, design/gdd/residents-seal.md R2–R4). Pure over a game
## state `st`. st.town.residents = {resident id → {home: plot id | "", work: plot id | "builder" |
## "falaj_keeper" | "", role: "" | "storyteller" | "advisor" | "apprentice"}} for everyone living in
## the quarter now (day-1 residents from a new game; rescued ones once their person is home).
## Assigning is free and never punished (Claude's default, Kayed may overrule).

const HOME_CATEGORIES: Array[StringName] = [&"home", &"elder_home"]
const WORK_CATEGORIES: Array[StringName] = [&"shop", &"workshop", &"garden"]
const LEAD_JOBS: Array[String] = ["builder", "falaj_keeper"]
const ROLES: Dictionary = {"storyteller": &"elder", "advisor": &"elder", "apprentice": &"child"}


## The day-1 residents of a new game, in their houses — and ALL without work (M12 playtest, Kayed:
## "they all start jobless so you can be introduced to them"), the mason and the falaj keeper too:
## until Humaid takes them on, nothing is built or dug. `with_trades` (old saves) keeps the two leads at
## their trades, as they already were.
static func new_residents(with_trades: bool = false) -> Dictionary:
	var out: Dictionary = {}
	for id: String in ResidentData.resident_ids():
		var r: ResidentDef = ResidentData.resident(id)
		if r.arrives == &"day1":
			out[id] = {"home": String(r.start_home), "work": String(r.start_job) if with_trades else "", "role": ""}
	return out


## The lead of this trade is working at it (Ustad Juma as the builder, Hamdan as the falaj keeper).
static func lead_at_work(st: Dictionary, id: String) -> bool:
	var r: ResidentDef = ResidentData.resident(id)
	return r != null and job_of(st, id) == String(r.work_type)


## A rescued person is home (People's flag, read from `st` so this stays pure).
static func person_home(st: Dictionary, person: String) -> bool:
	var flags: Dictionary = st["flags"]
	if person == "khalfan" and bool(flags.get("found_khalfan", false)):
		return true
	return String(flags.get("person_" + person, "")) == "home"


## Rescued residents whose person came home get an entry (unhoused, jobless). Returns who arrived.
static func sync_arrivals(st: Dictionary) -> Array:
	var res: Dictionary = st["town"]["residents"]
	var arrived: Array = []
	for id: String in ResidentData.resident_ids():
		var r: ResidentDef = ResidentData.resident(id)
		if r.arrives == &"rescued" and not res.has(id) and person_home(st, String(r.person_id)):
			res[id] = {"home": "", "work": "", "role": ""}
			arrived.append(id)
	return arrived


static func present(st: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: String in ResidentData.resident_ids():
		if st["town"]["residents"].has(id):
			out.append(id)
	return out


static func home_of(st: Dictionary, id: String) -> String:
	return String((st["town"]["residents"].get(id, {}) as Dictionary).get("home", ""))


static func job_of(st: Dictionary, id: String) -> String:
	return String((st["town"]["residents"].get(id, {}) as Dictionary).get("work", ""))


static func role_of(st: Dictionary, id: String) -> String:
	return String((st["town"]["residents"].get(id, {}) as Dictionary).get("role", ""))


static func occupants(st: Dictionary, plot: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in present(st):
		if home_of(st, id) == plot:
			out.append(id)
	return out


static func workers(st: Dictionary, plot: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in present(st):
		if job_of(st, id) == plot:
			out.append(id)
	return out


static func needs_job(r: ResidentDef) -> bool:
	return r.life_stage == &"adult"


## Housed residents need nothing more; adults without a job (the leads always have theirs) are jobless.
static func unhoused(st: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: String in present(st):
		if home_of(st, id) == "":
			out.append(id)
	return out


static func jobless(st: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: String in present(st):
		if needs_job(ResidentData.resident(id)) and home_of(st, id) != "" and job_of(st, id) == "":
			out.append(id)
	return out


## Lives at `plot` (someone calls it home). Replacing/removing it waits until they move.
static func is_lived_in(st: Dictionary, plot: String) -> bool:
	return not occupants(st, plot).is_empty()


## "" or why not. `plot` = "" moves them out (unhoused).
static func set_home(st: Dictionary, id: String, plot: String) -> String:
	if not st["town"]["residents"].has(id):
		return "%s doesn't live in the quarter yet." % ResidentData.name_of(id)
	if plot != "":
		var b: BuildingDef = _built(st, plot)
		if b == null or not b.category in HOME_CATEGORIES:
			return "That's not a home."
		if home_of(st, id) != plot and occupants(st, plot).size() >= b.housing_slots:
			return "The %s is full (%d of %d)." % [b.display_name, occupants(st, plot).size(), b.housing_slots]
	st["town"]["residents"][id]["home"] = plot
	return ""


## "" or why not. `plot` = "" leaves their job. The two leads keep their trades.
static func set_job(st: Dictionary, id: String, plot: String) -> String:
	if not st["town"]["residents"].has(id):
		return "%s doesn't live in the quarter yet." % ResidentData.name_of(id)
	var r: ResidentDef = ResidentData.resident(id)
	if String(r.work_type) in LEAD_JOBS:
		# The mason and the falaj keeper: their work is their trade, taken on (or left) through Humaid.
		if plot != "" and plot != String(r.work_type):
			return "%s's work is %s." % [r.display_name, "building" if r.work_type == &"builder" else "the falaj"]
		if plot == "" and TownRules.leading(st, id) != "":
			return "%s is in the middle of a job." % r.display_name
		st["town"]["residents"][id]["work"] = plot
		return ""
	if not needs_job(r):
		return "%s doesn't take a job%s." % [r.display_name, " — maybe a light role" if r.life_stage != &"adult" else ""]
	if plot != "":
		var b: BuildingDef = _built(st, plot)
		if b == null or not b.category in WORK_CATEGORIES or b.work_slots <= 0:
			return "That's not a workplace."
		if job_of(st, id) != plot and workers(st, plot).size() >= b.work_slots:
			return "The %s has no free work (%d of %d)." % [b.display_name, workers(st, plot).size(), b.work_slots]
	st["town"]["residents"][id]["work"] = plot
	return ""


## Light roles: elders storyteller/advisor, children apprentice; "" clears. No slot, a small fit bonus.
static func set_role(st: Dictionary, id: String, role: String) -> String:
	if not st["town"]["residents"].has(id):
		return "%s doesn't live in the quarter yet." % ResidentData.name_of(id)
	var r: ResidentDef = ResidentData.resident(id)
	if role != "" and (not ROLES.has(role) or ROLES[role] != r.life_stage):
		return "That role isn't for %s." % r.display_name
	st["town"]["residents"][id]["role"] = role
	return ""


## A workplace came down (removed or replaced): its workers are out of work.
static func vacate_work(st: Dictionary, plot: String) -> void:
	for id: String in workers(st, plot):
		st["town"]["residents"][id]["work"] = ""


## What someone is doing, for people lists: their job, a light role, or their craft (no work yet).
static func doing(st: Dictionary, id: String) -> String:
	var r: ResidentDef = ResidentData.resident(id)
	var job: String = job_of(st, id)
	if job in LEAD_JOBS:
		return r.craft_line
	if job != "":
		return "works at the %s" % TownRules.building_name(TownRules.built_on(st, job))
	var role: String = role_of(st, id)
	if role != "":
		return "the quarter's %s" % role
	return r.craft_line


## Neighbouring plots of `plot` (lot centres within NEAR metres: beside it and across the street).
const NEAR: float = 16.0


static func neighbours(plot: String) -> Array[String]:
	var p: PlotDef = TownData.plot(plot)
	var out: Array[String] = []
	if p == null:
		return out
	for id: String in TownData.plot_ids():
		if id != plot and TownData.plot(id).position.distance_to(p.position) <= NEAR:
			out.append(id)
	return out


static func _built(st: Dictionary, plot: String) -> BuildingDef:
	var b: String = TownRules.built_on(st, plot)
	return TownData.building(b) if b != "" else null


## "" if st.town.residents is valid (ids, presence, homes, jobs, roles, slots). Saved ids are untrusted.
static func validate(st: Dictionary) -> String:
	var town: Dictionary = st["town"]
	if typeof(town.get("residents")) != TYPE_DICTIONARY:
		return "town.residents must be an object"
	var homes: Dictionary = {}
	var jobs: Dictionary = {}
	for id: Variant in town["residents"]:
		var r: ResidentDef = ResidentData.resident(String(id))
		if r == null:
			return "town has an unknown resident"
		if r.arrives == &"rescued" and not person_home(st, String(r.person_id)):
			return "a resident lives in the quarter who isn't home yet"
		var e: Variant = town["residents"][id]
		if typeof(e) != TYPE_DICTIONARY or typeof(e.get("home")) != TYPE_STRING or typeof(e.get("work")) != TYPE_STRING \
				or typeof(e.get("role")) != TYPE_STRING:
			return "a resident must be {home, work, role}"
		var home: String = e["home"]
		if home != "":
			var hb: String = String(town["plots"].get(home, ""))
			var hd: BuildingDef = TownData.building(hb) if hb != "" else null
			if hd == null or not hd.category in HOME_CATEGORIES:
				return "a resident's home isn't a home"
			homes[home] = int(homes.get(home, 0)) + 1
			if int(homes[home]) > hd.housing_slots:
				return "a home holds more people than it can"
		var work: String = e["work"]
		if work in LEAD_JOBS:
			if String(r.work_type) != work:
				return "a resident has another's trade"
		elif work != "":
			if not needs_job(r):
				return "a child or elder has a job"
			var wb: String = String(town["plots"].get(work, ""))
			var wd: BuildingDef = TownData.building(wb) if wb != "" else null
			if wd == null or not wd.category in WORK_CATEGORIES:
				return "a resident's job isn't at a workplace"
			jobs[work] = int(jobs.get(work, 0)) + 1
			if int(jobs[work]) > wd.work_slots:
				return "a workplace has more workers than it can"
		var role: String = e["role"]
		if role != "" and (not ROLES.has(role) or ROLES[role] != r.life_stage):
			return "a resident has a role that isn't theirs"
	return ""
