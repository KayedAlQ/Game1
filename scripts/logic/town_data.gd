class_name TownData
extends RefCounted
## The town registry (M10): ids → BuildingDef / PlotDef / DistrictDef / WorkerDef from data/town/.
## Unknown ids are not part of the town (saves are checked against this).

const BUILDINGS_DIR: String = "res://data/town/buildings/"
const WORKERS_DIR: String = "res://data/town/workers/"
const DISTRICTS: Array[String] = ["res://data/town/districts/fereej_al_bir.tres"]
const BUILDING_ORDER: Array[String] = ["house_coral", "house_barjeel", "elder_house", "elder_house_large",
	"dukkan", "workshop", "garden_small", "garden_dates"]
const WORKER_ORDER: Array[String] = ["juma", "hamdan", "salem", "rashid", "hilal", "saeed"]
const SIZES: Array[StringName] = [&"small", &"medium", &"large"]
## F1 (Kayed, "Build times"): work points by size.
const WORK_POINTS: Dictionary = {&"small": 4, &"medium": 8, &"large": 12}
## Helpers allowed by size (Kayed, "Helpers"): small = builder only.
const HELPER_CAP: Dictionary = {&"small": 0, &"medium": 2, &"large": 4}

static var _buildings: Dictionary = {}
static var _workers: Dictionary = {}
static var _plots: Dictionary = {} ## id → PlotDef
static var _plot_order: Array[String] = []
static var _districts: Array[DistrictDef] = []


static func building(id: String) -> BuildingDef:
	if not _buildings.has(id):
		var path: String = BUILDINGS_DIR + id + ".tres"
		_buildings[id] = load(path) as BuildingDef if id.is_valid_identifier() and ResourceLoader.exists(path) else null
	return _buildings[id]


static func worker(id: String) -> WorkerDef:
	if not _workers.has(id):
		var path: String = WORKERS_DIR + id + ".tres"
		_workers[id] = load(path) as WorkerDef if id.is_valid_identifier() and ResourceLoader.exists(path) else null
	return _workers[id]


static func plot(id: String) -> PlotDef:
	_load_districts()
	return _plots.get(id) as PlotDef


static func plot_ids() -> Array[String]:
	_load_districts()
	return _plot_order.duplicate()


static func districts() -> Array[DistrictDef]:
	_load_districts()
	return _districts.duplicate()


static func building_ids() -> Array[String]:
	return BUILDING_ORDER.duplicate()


## Everyone who can help on a build (role helper), in display order.
static func helper_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in WORKER_ORDER:
		var w: WorkerDef = worker(id)
		if w and w.role == &"helper":
			out.append(id)
	return out


## Builders (role builder), in display order.
static func builder_ids() -> Array[String]:
	return lead_ids(&"builder")


## Workers who lead a job of a kind: &"builder" (buildings: Ustad Juma) or &"falaj_keeper" (falaj: Hamdan).
static func lead_ids(role: StringName) -> Array[String]:
	var out: Array[String] = []
	for id: String in WORKER_ORDER:
		var w: WorkerDef = worker(id)
		if w and w.role == role:
			out.append(id)
	return out


## Every worker who can lead some job (builders and falaj keepers).
static func all_lead_ids() -> Array[String]:
	var out: Array[String] = lead_ids(&"builder")
	out.append_array(lead_ids(&"falaj_keeper"))
	return out


static var _pieces: Dictionary = {}


## A falaj piece kind: "plain" | "split" | "gate" | "cistern" (M11).
static func piece(id: String) -> ChannelPieceDef:
	if not _pieces.has(id):
		var path: String = "res://data/town/channel_pieces/%s.tres" % id
		_pieces[id] = load(path) as ChannelPieceDef if id.is_valid_identifier() and ResourceLoader.exists(path) else null
	return _pieces[id]


## The district by id (the Well quarter is the only one in M11).
static func district(id: String) -> DistrictDef:
	for d: DistrictDef in districts():
		if String(d.id) == id:
			return d
	return null


static func work_points(b: BuildingDef) -> int:
	if b == null:
		return 0
	return b.work_points if b.work_points > 0 else int(WORK_POINTS.get(b.size, 4))


static func helper_cap(b: BuildingDef) -> int:
	return int(HELPER_CAP.get(b.size, 0)) if b else 0


static func _load_districts() -> void:
	if not _districts.is_empty():
		return
	for path: String in DISTRICTS:
		var d: DistrictDef = load(path) as DistrictDef
		if d == null:
			continue
		_districts.append(d)
		for p: PlotDef in d.plots:
			_plots[String(p.id)] = p
			_plot_order.append(String(p.id))
