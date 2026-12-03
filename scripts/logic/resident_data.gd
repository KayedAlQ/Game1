class_name ResidentData
extends RefCounted
## Registry for M12's people data: residents (data/residents), the checklist (data/checklist), the seal
## numbers (data/balance/seal.tres) and Al-Muhsin's blueprints (data/town/blueprints). Unknown ids are
## not residents (saves are checked against this).

const ORDER: Array[String] = ["juma", "rashid", "noura", "saeed", "mariam", "salem", "fatima", "hilal",
	"hamdan", "shamsa", "khalfan", "mubarak", "sheikha", "sultan", "latifa", "alia", "khamis", "ahmad"]
const CHECKLIST_ORDER: Array[String] = ["story_khalfan", "story_majlis", "need_homes_watered", "need_nobody_waiting", "need_work",
	"wish_juma_0", "wish_juma_1", "wish_rashid_0", "wish_rashid_1", "wish_noura_0", "wish_saeed_0", "wish_mariam_0",
	"wish_salem_0", "wish_fatima_0", "wish_fatima_1", "wish_hilal_0", "wish_hamdan_0", "wish_hamdan_1", "wish_shamsa_0",
	"wish_khalfan_0", "wish_khalfan_1", "hidden_palms"]

static var _residents: Dictionary = {}
static var _items: Dictionary = {}
static var _balance: SealBalance
static var _blueprints: Dictionary = {}


static func resident(id: String) -> ResidentDef:
	if not _residents.has(id):
		var path: String = "res://data/residents/%s.tres" % id
		_residents[id] = load(path) as ResidentDef if id.is_valid_identifier() and ResourceLoader.exists(path) else null
	return _residents[id]


static func resident_ids() -> Array[String]:
	return ORDER.duplicate()


static func item(id: String) -> ChecklistItemDef:
	if not _items.has(id):
		var path: String = "res://data/checklist/%s.tres" % id
		_items[id] = load(path) as ChecklistItemDef if id.is_valid_identifier() and ResourceLoader.exists(path) else null
	return _items[id]


static func items(district_id: String) -> Array[ChecklistItemDef]:
	var out: Array[ChecklistItemDef] = []
	for id: String in CHECKLIST_ORDER:
		var it: ChecklistItemDef = item(id)
		if it and String(it.district_id) == district_id:
			out.append(it)
	return out


static func balance() -> SealBalance:
	if _balance == null:
		_balance = load("res://data/balance/seal.tres") as SealBalance
	return _balance


static func blueprint(district_id: String) -> BlueprintDef:
	if not _blueprints.has(district_id):
		var path: String = "res://data/town/blueprints/%s.tres" % district_id
		_blueprints[district_id] = load(path) as BlueprintDef if ResourceLoader.exists(path) else null
	return _blueprints[district_id]


## A person's name: a resident, else a worker definition, else the id.
static func name_of(id: String) -> String:
	var r: ResidentDef = resident(id)
	if r:
		return r.display_name
	var w: WorkerDef = TownData.worker(id)
	return w.display_name if w else id
