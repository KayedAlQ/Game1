extends Node3D
## Al-Nadra, grey-box (M10; design/gdd/town-district.md): the square with the Well, Umm Saif's
## house (Humaid's home: sleep + save) and the Well quarter (Fereej al-Bir) with its 8 plots.
## The town is the menu: walk to a plot to plan, to its site crate to fill it, to the Well to go
## down (mornings only), home to sleep or save.
##
## Construction never moves time: sync() credits the work shifts that passed (ConstructionRules)
## after every calendar move, on load and on arrival, then redraws the plots and says what started
## or finished. Every action goes through TownRules on GameState.data.

signal back_requested
signal well_entered

const BOOT_SCENE: String = "res://scenes/main/boot.tscn"
const DUNGEON_SCENE: String = "res://scenes/dungeon/layer_1/section_a.tscn"
const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const INTERACTABLE_SCENE: PackedScene = preload("res://scenes/components/interactable.tscn")
const GROUP: StringName = &"town"
const HOME_SPOT: Vector3 = Vector3(-15.0, 0.0, 2.0) ## in front of Umm Saif's door
const WELL_POINT_HEIGHT: float = 1.3
const START_POSITION: Vector3 = Vector3(0, 0.05, 8)
const MAJLIS_ROOM_AT: Vector3 = Vector3(200, 0, 0) ## M13: the room inside (out of sight of the square)
const MAJLIS_DOOR_OUTSIDE: Vector3 = Vector3(14.6, 0.05, 2.0) ## on the square, in front of the majlis door

## Tests turn this off: no scene changes, no checkpoint write.
var auto_route: bool = true
## Screenshot setup (tools/check.sh): a plan with its crate, a site half built and a finished
## garden, seen from the head of the street. Never set in play.
@export var demo: bool = false
## Screenshot setup (M11): a finished, watered channel from the falaj head past the elder's house,
## a gated branch, a planned branch with its crate, and Hamdan's planner open over it.
@export var falaj_demo: bool = false
## Screenshot setups (M12): the blueprint overlay over a part-built quarter; the quarter board open.
@export var blueprint_demo: bool = false
@export var board_demo: bool = false
@export var board_page: int = 0 ## screenshot: 0 overview, 1 checklist, 2 people
@export var board_person: int = -1 ## screenshot: whose card (index into the people present)
var pause_menu: PauseMenu
var menu: TownMenu
var _views: Dictionary = {} ## plot id → PlotView
var _juma: Node3D
var _hamdan: Node3D
var falaj_view: FalajView
var planner: FalajPlanner
var _district: DistrictDef
var quarter: QuarterBoard ## M12 (playtest: a bulletin board of pinned cards): district, checklist, people
var overlay: BlueprintOverlay ## M12: Al-Muhsin's blueprints ([B]/(Y))
var _people: Node3D ## M12: residents walking the quarter (talk to them)
var _people_key: String = ""
var _last_ticked: Dictionary = {} ## checklist items ticked at the last check (to announce a lost tick)
var _message_tween: Tween
var _chosen: Array = [] ## helpers picked on the helper page
var _menu_plot: String = ""
var majlis_room: MajlisRoom ## M13: the rebuilt majlis, inside (built away from the square)
var majlis_talk: MajlisTalk ## M13: the guest list and the conversation card
var in_majlis: bool = false
## Screenshot setup (M13): the majlis rebuilt, the evening, Humaid inside; 1 = a talk open, 2 = choices.
@export var majlis_demo: int = 0

@onready var _message: Label = %MessageLabel


func _ready() -> void:
	(%Humaid as HumaidController).strike_enabled = false # no hammer swings in town
	_build_world()
	var home := SafeSpot.new()
	home.name = "HomeSpot"
	home.title = "Umm Saif's house"
	home.town_exit = false
	home.prompt_text = "Umm Saif's house (sleep · save)"
	home.position = HOME_SPOT
	add_child(home)
	_message.modulate.a = 0.0
	# M12: several things can happen at once (a tick, a bond, a building): wrap, one per line, growing up.
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_message.offset_left = -560.0
	_message.offset_right = 560.0
	_message.offset_top = -330.0
	_message.add_theme_font_size_override("font_size", 24)
	_message.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.12))
	_message.add_theme_constant_override("outline_size", 8)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.back_requested.connect(_go_back)
	menu = TownMenu.new()
	menu.name = "TownMenu"
	add_child(menu)
	menu.closed.connect(func() -> void: _menu_plot = "")
	quarter = QuarterBoard.new()
	quarter.name = "QuarterBoard"
	add_child(quarter)
	quarter.changed.connect(func() -> void: _after_action(""))
	planner = FalajPlanner.new()
	planner.name = "FalajPlanner"
	planner.setup(_district, menu)
	add_child(planner)
	planner.changed.connect(func() -> void: _after_action(""))
	planner.closed.connect(func() -> void: (%Humaid as HumaidController).input_enabled = true)
	planner.word_requested.connect(func(key: String) -> void: _helper_page(key, []))
	majlis_talk = MajlisTalk.new()
	majlis_talk.name = "MajlisTalk"
	add_child(majlis_talk)
	majlis_talk.finished.connect(_on_sitting_finished)
	majlis_talk.closed.connect(func() -> void: _refresh_majlis())
	EventBus.before_save.connect(_on_before_save)
	EventBus.state_loaded.connect(_on_state_loaded)
	EventBus.slot_changed.connect(func(_s: StringName) -> void: _announce(sync()))
	var ret: Dictionary = SceneRouter.take_return(scene_file_path)
	if not ret.is_empty():
		_place_humaid(ret["position"], float(ret["yaw"]))
		if ret.get("loaded", false):
			show_message("Loaded.")
	add_child(CalendarHud.new())
	add_child(InventoryScreen.new())
	if demo:
		_demo_setup()
	if falaj_demo:
		_falaj_demo_setup()
	if majlis_demo > 0:
		_majlis_demo_setup.call_deferred()
	if blueprint_demo or board_demo:
		var st: Dictionary = GameState.data
		st["town"]["plots"]["fb_plot_5"] = "workshop"
		st["town"]["plots"]["fb_plot_6"] = "dukkan"
		ResidentRules.set_job(st, "salem", "fb_plot_5")
		ResidentRules.set_job(st, "noura", "fb_plot_6")
		_place_humaid(Vector3(1.5, 0.05, -6), 0.0)
		if blueprint_demo:
			overlay.call_deferred(&"toggle")
		else:
			var who: String = ResidentRules.present(st)[board_person] if board_person >= 0 else ""
			quarter.call_deferred(&"open", ["overview", "checklist", "people"][clampi(board_page, 0, 2)], who)
	var events: Array = sync()
	if not events.is_empty():
		show_message("While you were away: " + _events_text(events))
	if auto_route:
		_ensure_checkpoint()


func _ensure_checkpoint() -> void:
	var err: Error = await Calendar.ensure_rewind_point()
	if err != OK and err != ERR_UNAVAILABLE and is_inside_tree():
		show_message("The week's checkpoint couldn't be saved: %s" % SaveService.last_error())


# --- time ------------------------------------------------------------------------------------

## Credits the work shifts since the town clock, starts/finishes jobs, redraws. Returns the events.
func sync() -> Array:
	var events: Array = ConstructionRules.catch_up(GameState.data, Calendar.day(), Calendar.slot())
	events.append_array(_people_events())
	_refresh_all()
	if in_majlis:
		_refresh_majlis()
	return events


## M12: rescued people who came home move in; the checklist ticks (rewards once) or loses ticks.
func _people_events() -> Array:
	var st: Dictionary = GameState.data
	var out: Array = []
	for id: String in ResidentRules.sync_arrivals(st):
		out.append({"kind": "arrived", "plot": "", "building": "", "who": id})
	out.append_array(ChecklistRules.update(st))
	var now: Dictionary = {}
	var ctx: Dictionary = ChecklistRules.context(st, String(_district.id))
	for it: ChecklistItemDef in ResidentData.items(String(_district.id)):
		if ChecklistRules._ticked(st, it, ctx):
			now[String(it.id)] = true
	for id: Variant in _last_ticked:
		if not now.has(id):
			out.append({"kind": "lost", "plot": "", "building": "", "item": String(id), "text": ResidentData.item(String(id)).text})
	_last_ticked = now
	return out


func _announce(events: Array) -> void:
	if not events.is_empty():
		show_message(_events_text(events))


func _after_action(plot_id: String, events: Array = []) -> void:
	events.append_array(ConstructionRules.try_start(GameState.data, Calendar.day()))
	events.append_array(_people_events())
	if plot_id != "" and not _refresh_all().has(plot_id):
		EventBus.town_changed.emit(StringName(plot_id)) # e.g. a crate change the view doesn't show
	elif plot_id == "":
		_refresh_all()
	if not events.is_empty():
		show_message(_events_text(events))


func _events_text(events: Array) -> String:
	var parts: PackedStringArray = []
	for e: Dictionary in events:
		var name_text: String = String(e.get("name", TownRules.building_name(String(e.get("building", "")))))
		var lead_name: String = ResidentData.name_of(String(e.get("lead", "juma")))
		var digging: bool = FalajRules.is_key(String(e.get("plot", "")))
		match String(e["kind"]):
			"started":
				var line: String = ("%s has started digging the %s." if digging else "%s has started the %s.") % [lead_name, name_text]
				if e.has("given"):
					line += " Half the old %s comes back: %s." % [TownRules.building_name(String(e["replaced"])), Inventory.given_text(e["given"])]
				parts.append(line)
			"finished":
				parts.append(("%s finished the %s. Water runs." % [lead_name, name_text]) if digging else "The %s is finished." % name_text)
			"arrived":
				parts.append("%s has come home to the quarter. Find them a home (the quarter board)." % ResidentData.name_of(String(e["who"])))
			"ticked":
				var bonus: String = ""
				if e.has("bond"):
					bonus = " (bond with %s +%d)" % [ResidentData.name_of(String(e["resident"])), int(e["bond"])]
				if e.has("unlocked"):
					bonus += " New building: %s." % TownRules.building_name(String(e["unlocked"]))
				parts.append("Checklist ✓ %s%s" % [String(e["text"]), bonus])
			"lost":
				parts.append("Checklist lost: %s (fix it to win it back)" % String(e["text"]))
	return "\n".join(parts)


# --- the Well ----------------------------------------------------------------------------------

## Down the Well: mornings only (Kayed 2026-12-03).
func go_down_the_well() -> void:
	var why: String = Calendar.can_do(&"dungeon")
	if why != "":
		show_message(why)
		return
	well_entered.emit()
	if auto_route:
		SceneRouter.fade_to(DUNGEON_SCENE)


# --- plot menu ---------------------------------------------------------------------------------

func plot_view(plot_id: String) -> PlotView:
	return _views.get(plot_id) as PlotView


func open_plot(plot_id: String) -> void:
	if plot_id == MajlisRules.PLOT and MajlisRules.is_rebuilt(GameState.data):
		enter_majlis() # M13: the majlis's door
		return
	_menu_plot = plot_id
	menu.set_status("")
	_plot_page(plot_id)


func _plot_page(plot_id: String) -> void:
	var st: Dictionary = GameState.data
	var p: PlotDef = TownData.plot(plot_id)
	var state: StringName = TownRules.plot_state(st, plot_id)
	var built: String = TownRules.built_on(st, plot_id)
	var lived: bool = TownRules.is_lived_in(st, plot_id)
	var lines: PackedStringArray = []
	lines.append("A %s plot for %s." % [String(p.size), _categories_text(p)])
	if built != "":
		lines.append("Standing: %s%s." % [TownRules.building_name(built), (" — %d people live here" % ResidentRules.occupants(st, plot_id).size()) if lived else ""])
	var items: Array = []
	match state:
		&"empty", &"built":
			items.append({"text": "Plan a replacement…" if built != "" else "Plan a building…",
				"cb": func() -> void: _choose_page(plot_id, false), "disabled": lived})
			if lived:
				items.append({"text": "Someone lives here.", "cb": func() -> void: pass, "disabled": true})
		&"planned", &"waiting":
			var pl: Dictionary = st["town"]["plans"][plot_id]
			lines.append("Plan: %s. Site crate: %s." % [TownRules.building_name(String(pl["building"])),
				"full" if TownRules.crate_full(st, plot_id) else "needs " + TownRules.needed_text(st, plot_id)])
			if state == &"waiting":
				lines.append("Waiting: " + TownRules.waiting_reason(st, plot_id))
				if (st["town"]["queue"] as Array).find(plot_id) > 0:
					items.append({"text": "Move to the front of Ustad Juma's list", "cb": func() -> void:
						menu.set_status(_or_done(TownRules.move_to_front(st, plot_id), "Moved to the front."))
						_after_action(plot_id)
						_plot_page(plot_id)})
			else:
				items.append({"text": "Give Ustad Juma the word…", "cb": func() -> void: _helper_page(plot_id, [])})
			items.append({"text": "Change the plan…", "cb": func() -> void: _choose_page(plot_id, true)})
			items.append({"text": "Cancel the plan (the crate goes back to the storeroom)", "cb": func() -> void:
				TownRules.cancel_plan(st, plot_id)
				menu.set_status("Plan cancelled. Everything in the crate is back in the storeroom.")
				_after_action(plot_id)
				_plot_page(plot_id)})
		&"building":
			var w: Dictionary = st["town"]["works"][plot_id]
			var b: BuildingDef = TownData.building(String(w["building"]))
			lines.append("Building: %s — %d of %d work done. %s%s." % [b.display_name, int(w["progress"]), TownData.work_points(b),
				ResidentData.name_of(String(w["builder"])), _crew_text(w["helpers"])])
			var why: String = help_reason(plot_id)
			items.append({"text": "Help for this slot" + ("" if why == "" else " — " + why), "disabled": why != "",
				"cb": func() -> void:
					menu.set_status(help(plot_id))
					_plot_page(plot_id)})
			items.append({"text": "Stop the build (half the materials back to the storeroom)", "cb": func() -> void:
				var r: Dictionary = TownRules.cancel_build(st, plot_id)
				menu.set_status("Stopped. Back to the storeroom: %s." % BuildRules.cost_text(r["refund"]) if r["reason"] == "" else r["reason"])
				_after_action(plot_id)
				_plot_page(plot_id)})
	if built != "" and state != &"building":
		items.append({"text": "Remove the %s (half back to the storeroom)" % TownRules.building_name(built), "disabled": lived,
			"cb": func() -> void:
				var r: Dictionary = TownRules.remove(st, plot_id)
				menu.set_status(("Removed. Back to the storeroom: %s." % BuildRules.cost_text(r["refund"])) if r["reason"] == "" else r["reason"])
				_after_action(plot_id)
				_plot_page(plot_id)})
	items.append({"text": "Leave", "cb": menu.close})
	menu.show_page(_plot_title(plot_id), "\n".join(lines), items)


func _choose_page(plot_id: String, changing: bool) -> void:
	var st: Dictionary = GameState.data
	var built: String = TownRules.built_on(st, plot_id)
	var items: Array = []
	for id: String in TownRules.fitting_buildings_for(st, plot_id):
		var b: BuildingDef = TownData.building(id)
		var same: bool = id == built
		items.append({"text": "%s — %s · %s · ~%s" % [b.display_name, BuildRules.cost_text(b.cost), String(b.size), days_text(b)]
			+ (" — already built here" if same else ""), "disabled": same, "cb": func() -> void:
				var why: String = TownRules.change_plan(st, plot_id, id) if changing else TownRules.plan(st, plot_id, id)
				menu.set_status(_or_done(why, "Planned: %s. Its site crate is beside the plot." % b.display_name))
				_after_action(plot_id)
				_plot_page(plot_id)})
	items.append({"text": "Back", "cb": func() -> void: _plot_page(plot_id)})
	menu.show_page("What goes here?", "Planning is free. Materials go in the site crate; Ustad Juma builds it.", items)


## Choosing helpers, then giving the word. Small buildings: the word alone.
func _helper_page(plot_id: String, chosen: Array) -> void:
	var st: Dictionary = GameState.data
	_chosen = chosen
	var pl: Dictionary = st["town"]["plans"][plot_id]
	var cap: int = TownRules.job_cap(pl)
	var items: Array = []
	var body: String = ("Hamdan digs this one alone." if FalajRules.is_key(plot_id) else "Ustad Juma builds the small ones alone.") if cap == 0 \
		else "Up to %d helpers. Each is worth half a builder; their own work pauses while they help." % cap
	for h: String in TownRules.helper_candidates(st["town"], pl):
		if cap == 0:
			break
		var on: bool = h in chosen
		var free: bool = TownRules.helper_free(st, h)
		items.append({"text": "%s %s — %s" % ["[x]" if on else "[  ]", ResidentData.name_of(h), TownRules.helper_status(st, h)],
			"disabled": not free or (not on and chosen.size() >= cap), "cb": func() -> void:
				var next: Array = chosen.duplicate()
				if on:
					next.erase(h)
				else:
					next.append(h)
				_helper_page(plot_id, next)})
	items.append({"text": "Give the word" + (" (%d helpers)" % chosen.size() if cap > 0 else ""), "cb": func() -> void:
		var why: String = give_word(plot_id, chosen)
		var lead: String = "Hamdan" if FalajRules.is_key(plot_id) else "Ustad Juma"
		var said: String = _or_done(why, "%s nods. %s" % [lead, _word_status(plot_id)])
		_back_from_word(plot_id, said)})
	items.append({"text": "Back", "cb": func() -> void: _back_from_word(plot_id, "")})
	menu.show_page("Give the word: %s" % TownRules.job_name(pl), body, items)


## After the helper page: buildings go back to their plot page, channels to wherever they came from.
func _back_from_word(key: String, said: String) -> void:
	if FalajRules.is_key(key):
		if planner.is_open():
			menu.close()
			planner.set_status(said)
		elif GameState.data["town"]["plans"].has(key):
			_crate_page(key)
			menu.set_status(said)
		else:
			menu.close()
			show_message(said)
		return
	menu.set_status(said)
	_plot_page(key)


func _word_status(plot_id: String) -> String:
	var st: Dictionary = GameState.data
	if st["town"]["works"].has(plot_id):
		return "Work has started."
	return "Waiting: " + TownRules.waiting_reason(st, plot_id) + "."


# --- crate menu ---------------------------------------------------------------------------------

func open_crate(plot_id: String) -> void:
	if not GameState.data["town"]["plans"].has(plot_id):
		return
	_menu_plot = plot_id
	menu.set_status("")
	_crate_page(plot_id)


func _crate_page(plot_id: String) -> void:
	var st: Dictionary = GameState.data
	var pl: Dictionary = st["town"]["plans"].get(plot_id, {})
	if pl.is_empty():
		menu.close()
		return
	var need: Dictionary = TownRules.needed(st, plot_id)
	var items: Array = []
	var lines: PackedStringArray = []
	lines.append("In the crate: %s." % (BuildRules.cost_text(pl["crate"]) if not (pl["crate"] as Dictionary).is_empty() else "nothing yet"))
	lines.append("Still needed: %s." % (BuildRules.cost_text(need) if not need.is_empty() else "nothing — the crate is full"))
	lines.append("What goes in is kept for this building only.")
	var falaj: bool = FalajRules.is_key(plot_id)
	if need.is_empty() and not plot_id in st["town"]["queue"]:
		lines.append("Waiting for the word (%s)." % ("here or in Hamdan's planner" if falaj else "at the plot"))
	var ids: Array = need.keys()
	ids.sort()
	for id: Variant in ids:
		var have: int = Inventory.count(String(id))
		var n: int = mini(int(need[id]), have)
		var item_name: String = Items.display_name(String(id))
		items.append({"text": "Put in %d %s from the bag (bag: %d)" % [n, item_name, have], "disabled": n <= 0,
			"cb": func() -> void:
				var moved: Dictionary = put_in(plot_id, {String(id): n})
				menu.set_status("Put in: %s." % BuildRules.cost_text(moved))
				_crate_page(plot_id)})
	var storable: bool = false
	for id: Variant in need:
		storable = storable or Storage.count(String(id)) > 0
	if not need.is_empty():
		items.append({"text": "Fill from the storeroom" + ("" if storable else " — the storeroom has none of what this crate needs"),
			"disabled": not storable, "cb": func() -> void:
				var moved: Dictionary = fill_crate(plot_id)
				menu.set_status("From the storeroom: %s." % BuildRules.cost_text(moved))
				_crate_page(plot_id)})
	if falaj and not plot_id in st["town"]["queue"]:
		items.append({"text": "Give Hamdan the word…", "cb": func() -> void: _helper_page(plot_id, [])})
	elif falaj:
		lines.append("Waiting: " + TownRules.waiting_reason(st, plot_id) + ".")
	items.append({"text": "Leave", "cb": menu.close})
	menu.show_page("Site crate: %s" % TownRules.job_name(pl), "\n".join(lines), items)


# --- actions (also used by tests) ---------------------------------------------------------------

func plan(plot_id: String, building_id: String) -> String:
	var why: String = TownRules.plan(GameState.data, plot_id, building_id)
	if why == "":
		_after_action(plot_id)
	return why


func put_in(plot_id: String, chosen: Dictionary) -> Dictionary:
	var moved: Dictionary = TownRules.put_in(GameState.data, plot_id, chosen)
	_after_action(plot_id)
	return moved


func fill_crate(plot_id: String) -> Dictionary:
	var moved: Dictionary = TownRules.fill_from_storeroom(GameState.data, plot_id)
	_after_action(plot_id)
	return moved


func give_word(plot_id: String, helpers: Array) -> String:
	var why: String = TownRules.give_word(GameState.data, plot_id, helpers)
	if why == "":
		_after_action(plot_id)
	return why


## "" if Humaid may help on this plot's build right now, else why not.
func help_reason(plot_id: String) -> String:
	var why: String = TownRules.can_help(GameState.data, plot_id)
	if why != "":
		return why
	if not Calendar.slot() in ConstructionRules.WORK_SLOTS:
		return "The workers have stopped for the day."
	return Calendar.can_do(&"town_outdoor")


## Humaid works beside them for this slot (one slot; counted when time moves on).
func help(plot_id: String) -> String:
	var why: String = help_reason(plot_id)
	if why != "":
		return why
	var b: String = TownRules.building_name(String(GameState.data["town"]["works"][plot_id]["building"]))
	var events: Array = ConstructionRules.help_now(GameState.data, plot_id) # his part shows at once
	_refresh_all()
	_announce(events)
	Calendar.spend(&"town_outdoor") # the slot is used up; the next shift's work shows as it begins
	return "You work beside Ustad Juma on the %s until the %s." % [b, CalendarRules.slot_name(Calendar.slot()).to_lower()]


# --- helpers ------------------------------------------------------------------------------------

## "~1 day" for Ustad Juma alone outside summer (F1: 2 points a shift, 2 shifts a day).
static func days_text(b: BuildingDef) -> String:
	var shifts: int = ceili(float(TownData.work_points(b)) / float(ConstructionRules.BUILDER_POINTS))
	var days: int = ceili(float(shifts) / 2.0)
	return "%d day%s" % [days, "" if days == 1 else "s"]


func _plot_title(plot_id: String) -> String:
	var st: Dictionary = GameState.data
	var built: String = TownRules.built_on(st, plot_id)
	return TownRules.building_name(built) if built != "" else "An empty plot"


func _categories_text(p: PlotDef) -> String:
	var names: PackedStringArray = []
	for c: StringName in p.allowed_categories:
		names.append({&"home": "a home", &"elder_home": "an elder's home", &"shop": "a shop", &"workshop": "a workshop",
			&"garden": "a garden", &"majlis": "the quarter's majlis"}.get(c, String(c)))
	return " or ".join(names)


func _crew_text(helpers: Array) -> String:
	if helpers.is_empty():
		return " alone"
	var names: PackedStringArray = []
	for h: Variant in helpers:
		names.append(ResidentData.name_of(String(h)))
	return " with " + ", ".join(names)


func _or_done(why: String, done: String) -> String:
	return why if why != "" else done


## Redraws every plot and the falaj, and emits town_changed once for each plot that changed (M10
## review #7). Water is solved once here (M11) and shown on the buildings and channels.
func _refresh_all() -> Array[String]:
	var changed: Array[String] = []
	var solve: Dictionary = FalajRules.solve(GameState.data, String(_district.id))
	for id: String in _views:
		var v: PlotView = _views[id]
		if v.refresh():
			changed.append(id)
		var water: String = water_state(id, solve)
		if water != v.water_state():
			v.set_water(water)
			if not changed.has(id):
				changed.append(id)
	if falaj_view:
		falaj_view.refresh(solve)
	_place_juma()
	_place_people()
	if is_node_ready():
		for id: String in changed:
			EventBus.town_changed.emit(StringName(id))
	return changed


## "" (nothing built / needs no water) | "wet" | "dry" | "full" for a plot (M11).
func water_state(plot_id: String, solve: Dictionary = {}) -> String:
	var b: String = TownRules.built_on(GameState.data, plot_id)
	if b == "" or not TownData.building(b).needs_water:
		return ""
	if solve.is_empty():
		solve = FalajRules.solve(GameState.data, String(_district.id))
	if solve["served"].has(plot_id):
		return "wet"
	return "full" if solve["full"].has(plot_id) else "dry"


## [B]/(Y): show or hide Al-Muhsin's blueprints.
func toggle_blueprints() -> bool:
	var on: bool = overlay.toggle()
	show_message("Al-Muhsin's blueprints. Just a suggestion: build your own way if you like." if on else "Blueprints put away.")
	return on


# --- the majlis (M13, design/gdd/majlis-bonds.md) ----------------------------------------------------

## Through the majlis door: refused while it is in ruins or outside the evening (walking in is free;
## the evening is spent only when a sitting ends — Kayed 2026-12-03).
func enter_majlis() -> String:
	var why: String = MajlisRules.can_enter(GameState.data)
	if why == "":
		why = Calendar.can_do(&"social") # also "The moon has passed."
	if why != "":
		show_message(why)
		return why
	in_majlis = true
	_indoor_light(true)
	_refresh_majlis()
	_place_humaid(majlis_room.entry_position(), 0.0)
	show_message("The majlis is warm with lanterns and coffee. Walk up to someone to sit with them.")
	return ""


func leave_majlis() -> void:
	in_majlis = false
	_indoor_light(false)
	majlis_talk.set_guest_list("", [])
	_place_humaid(MAJLIS_DOOR_OUTSIDE, -PI * 0.5)


## Inside, the lanterns carry the room: the sun and the sky's ambient light are dimmed (restored outside).
func _indoor_light(inside: bool) -> void:
	var sun := get_node_or_null("Sun") as DirectionalLight3D
	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if sun:
		if not sun.has_meta("outdoor_energy"):
			sun.set_meta("outdoor_energy", sun.light_energy)
		sun.light_energy = 0.12 if inside else float(sun.get_meta("outdoor_energy"))
	if we and we.environment:
		if not we.has_meta("outdoor_ambient"):
			we.set_meta("outdoor_ambient", we.environment.ambient_light_energy)
		we.environment.ambient_light_energy = 0.12 if inside else float(we.get_meta("outdoor_ambient"))


## Sit with someone: their next talk, or a quiet evening once their talks are used up.
func sit_with(person: String) -> String:
	var why: String = Calendar.can_do(&"social")
	if why != "":
		show_message(why)
		return why
	var t: Dictionary = MajlisRules.next_talk(GameState.data, person)
	if t.is_empty():
		majlis_talk.open_quiet(person, MajlisRules.quiet_lines(GameState.data, person))
	else:
		majlis_talk.open_talk(person, t)
	return ""


## The sitting ended: the bond goes up, the evening is spent, then the card shows the bond now.
func _on_sitting_finished(person: String, talk_id: String, choice: int) -> void:
	var st: Dictionary = GameState.data
	var gain: int = 0
	if talk_id != "":
		gain = int(MajlisRules.finish_talk(st, person, talk_id, choice)["gain"])
	else:
		gain = MajlisRules.finish_quiet(st, person)
	Calendar.spend(&"social") # evening → night
	EventBus.bond_changed.emit(StringName(person), BondRules.points(st, person), BondRules.tier(st, person))
	majlis_talk.show_result("%s  (+%d)\nThe evening ends; the lanterns burn low." % [BondRules.view_text(st, person), gain])


## Who is gathered and how close Humaid is to each (the guest list, R5.7).
func _refresh_majlis() -> void:
	if majlis_room == null:
		return
	var st: Dictionary = GameState.data
	var guests: Array[String] = MajlisRules.guests(st)
	var prompts: Dictionary = {}
	var lines: PackedStringArray = []
	for id: String in guests:
		var fresh: bool = not MajlisRules.next_talk(st, id).is_empty()
		prompts[id] = "Sit with %s (%s)" % [BondRules.name_of(id), "something to talk about" if fresh else "a quiet evening"]
		lines.append("%s — %s%s" % [BondRules.name_of(id), BondRules.view_text(st, id), "  ✦" if fresh else ""])
	majlis_room.seat(guests, prompts)
	var evening: bool = Calendar.slot() == &"evening"
	if in_majlis:
		majlis_talk.set_guest_list("Tonight in the majlis%s  (✦ something to talk about)" % ("" if evening else " — the gathering is over"), lines)


## The quarter board (M12): the district view.
func open_quarter_board() -> void:
	quarter.open("overview")


## Talk to a resident (M12): their card, with a home / work / role to give (only face to face —
## the board itself just reads, M12 playtest 3).
func talk_to(id: String) -> void:
	quarter.open("people", id, true)


## Opens Hamdan's planner (from his planning board). Humaid stands still and his prompts hide.
func open_planner() -> void:
	(%Humaid as HumaidController).input_enabled = false
	planner.open()


## M12: everyone (but the two leads, who stand at their work) stands by their home's door, or waits
## in the square without one; walk up and talk to them.
func _place_people() -> void:
	if _people == null:
		return
	var st: Dictionary = GameState.data
	var key: String = str(st["town"]["residents"])
	if key == _people_key:
		return
	_people_key = key
	for c in _people.get_children():
		c.name = String(c.name) + "_old"
		c.queue_free()
	var per_plot: Dictionary = {}
	var waiting: int = 0
	for id: String in ResidentRules.present(st):
		if id == "juma" or id == "hamdan":
			continue
		var home: String = ResidentRules.home_of(st, id)
		var at: Vector3
		if home != "" and plot_view(home):
			var v: PlotView = plot_view(home)
			var n: int = int(per_plot.get(home, 0))
			per_plot[home] = n + 1
			at = v.to_global(Vector3(-2.4 + 1.2 * n, 0, v.footprint().y * 0.5 + 1.6))
		else:
			at = Vector3(-4.0 + 1.3 * waiting, 0, 6.5) # waiting in the square
			waiting += 1
		var r: ResidentDef = ResidentData.resident(id)
		var f: Node3D = _figure(_people, at, 6 if r.life_stage == &"child" else (7 if r.life_stage == &"elder" else 1))
		f.name = "Resident_" + id
		if r.life_stage == &"child":
			f.scale = Vector3(0.7, 0.7, 0.7)
		_talk_point(f, id)


func _talk_point(f: Node3D, id: String) -> void:
	var it := INTERACTABLE_SCENE.instantiate() as Interactable
	it.name = "Talk"
	it.prompt_text = "Talk to " + ResidentData.name_of(id)
	it.position = Vector3(0, 1.2, 0)
	f.add_child(it)
	it.interacted.connect(func(_by: Node) -> void: talk_to(id))


## Ustad Juma stands at the site he's building, or at his own door.
func _place_juma() -> void:
	if _juma == null:
		return
	var works: Dictionary = GameState.data["town"]["works"]
	var at: String = "fb_plot_2"
	for plot_id: Variant in works:
		if String(works[plot_id]["builder"]) == "juma":
			at = String(plot_id)
	var v: PlotView = plot_view(at)
	if v:
		_juma.global_position = v.to_global(Vector3(-1.5, 0, v.footprint().y * 0.5 + 1.2))
	# Hamdan: at the channel he's digging, else by his planning board.
	if _hamdan:
		var spot: Vector3 = _district.board_position + Vector3(1.4, 0, 0.6)
		for key: Variant in works:
			if String(works[key]["builder"]) == "hamdan" and works[key].has("falaj"):
				spot = FalajGrid.cell_center(_district, FalajGrid.parse(String(works[key]["falaj"]["start"]))) + Vector3(-0.8, 0, 0.8)
		_hamdan.global_position = spot


# --- scene glue -----------------------------------------------------------------------------------

func _place_humaid(pos: Vector3, yaw: float) -> void:
	var h: HumaidController = %Humaid
	h.global_position = pos
	h.velocity = Vector3.ZERO
	(h.get_node("Visual") as Node3D).rotation.y = yaw
	h.reset_physics_interpolation()
	if h.camera_rig:
		h.camera_rig.snap_to_target()


func _unhandled_input(event: InputEvent) -> void:
	if pause_menu.is_open() or menu.is_open() or planner.is_open() or quarter.is_open() or majlis_talk.is_open():
		return
	if event.is_action_pressed("build"): # M12: Al-Muhsin's blueprints
		get_viewport().set_input_as_handled()
		toggle_blueprints()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		pause_menu.open()


func _go_back() -> void:
	back_requested.emit()
	if auto_route:
		SceneRouter.go_to(BOOT_SCENE)


func _on_before_save() -> void:
	var p: Vector3 = %Humaid.global_position
	var visual := %Humaid.get_node("Visual") as Node3D
	GameState.data["player"] = {"scene": scene_file_path, "position": [p.x, p.y, p.z], "yaw": visual.rotation.y}


func _on_state_loaded() -> void:
	menu.close()
	var player: Dictionary = GameState.data.get("player", {})
	var saved_scene: String = str(player.get("scene", ""))
	if saved_scene != "" and saved_scene != scene_file_path:
		if auto_route:
			SceneRouter.resume_saved()
		return
	if saved_scene == scene_file_path and player.get("position") is Array and (player["position"] as Array).size() == 3:
		var pos: Array = player["position"]
		_place_humaid(Vector3(float(pos[0]), float(pos[1]), float(pos[2])), float(player.get("yaw", 0.0)))
	_announce(sync())


func show_message(text: String) -> void:
	_message.text = text
	_message.modulate.a = 1.0
	if _message_tween:
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_interval(2.5 + 1.5 * text.count("\n")) # longer for several lines
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.6)


func message_text() -> String:
	return _message.text


func _demo_setup() -> void:
	var st: Dictionary = GameState.data
	st["storage"] = {"coral_stone": 20, "old_timber": 20, "rope": 20, "iron_nails": 20}
	st["town"]["plots"]["fb_plot_7"] = "garden_dates"
	TownRules.plan(st, "fb_plot_3", "house_coral")
	st["inventory"] = {"coral_stone": 2}
	TownRules.put_in(st, "fb_plot_3", {"coral_stone": 2})
	st["town"]["works"]["fb_plot_4"] = {"building": "house_barjeel", "progress": 4, "builder": "juma", "helpers": ["salem"]}
	_place_humaid(Vector3(1.5, 0.05, -30), 0.0)


## M13 screenshots: the rebuilt majlis in the evening, Humaid inside; a talk with Mahra (2: at her answers).
func _majlis_demo_setup() -> void:
	var st: Dictionary = GameState.data
	st["town"]["plots"][MajlisRules.PLOT] = MajlisRules.BUILDING
	st["calendar"]["slot"] = "evening"
	st["town"]["clock"] = {"day": int(st["calendar"]["day"]), "slot": "evening"}
	BondRules.add(st, "mahra", 4)
	BondRules.add(st, "umm_saif", 11)
	_refresh_all()
	enter_majlis()
	_place_humaid(majlis_room.to_global(Vector3(0.0, 0.05, 1.2)), 0.0)
	sit_with("mahra")
	if majlis_demo >= 2:
		for i in 4:
			majlis_talk.press("Continue")


func _falaj_demo_setup() -> void:
	var st: Dictionary = GameState.data
	var did: String = String(_district.id)
	var main: Array[Vector2i] = []
	for j in range(37, 26, -1):
		main.append(Vector2i(7, j))
	var a: Dictionary = FalajRules.plan_stroke(st, did, main)
	FalajRules.finish(st, st["town"]["plans"][a["key"]]["falaj"])
	st["town"]["plans"].erase(a["key"])
	var east: Dictionary = FalajRules.plan_stroke(st, did, [Vector2i(7, 33), Vector2i(8, 33), Vector2i(9, 33)])
	FalajRules.finish(st, st["town"]["plans"][east["key"]]["falaj"])
	st["town"]["plans"].erase(east["key"])
	var west: Dictionary = FalajRules.plan_stroke(st, did, [Vector2i(7, 29), Vector2i(6, 29), Vector2i(5, 29), Vector2i(5, 28)])
	FalajRules.set_kind(st, west["key"], "6,29", "g")
	_place_humaid(Vector3(1.5, 0.05, -42), 0.0)
	planner.call_deferred(&"open")
	planner.call_deferred(&"set_cursor", Vector2i(6, 31))


# --- the grey-box world ---------------------------------------------------------------------------

func _build_world() -> void:
	_district = TownData.districts()[0]
	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	# Ground: the square (around the Well) and the Well quarter running north along one street.
	_box(world, "Ground", Vector3(0, -0.2, -24), Vector3(60, 0.4, 84), 0)
	_box(world, "WallS", Vector3(0, 1.5, 18.25), Vector3(60.5, 3, 0.5), 7)
	_box(world, "WallN", Vector3(0, 1.5, -66.25), Vector3(60.5, 3, 0.5), 7)
	_box(world, "WallW", Vector3(-30.25, 1.5, -24), Vector3(0.5, 3, 84), 7)
	_box(world, "WallE", Vector3(30.25, 1.5, -24), Vector3(0.5, 3, 84), 7)
	_mesh(world, "Street", Vector3(0, 0.01, -38), Vector3(6, 0.02, 52), 6)
	_mesh(world, "WellTiles", Vector3(0, 0.015, 0), Vector3(4.4, 0.02, 4.4), 3)
	# The Well, at the heart of the square.
	_cylinder(world, "Well", Vector3(0, 0.45, 0), 1.2, 0.9, 6)
	var well := _interactable(Vector3(0, WELL_POINT_HEIGHT, 0), "Go down the Well")
	well.name = "WellPoint"
	well.interacted.connect(func(_by: Node) -> void: go_down_the_well())
	# Umm Saif's house: fixed, not a plot (Kayed 2026-12-03). Humaid's home.
	_box(world, "UmmSaifHouse", Vector3(-20, 1.8, 2), Vector3(8, 3.6, 7), 11)
	_box(world, "UmmSaifBarjeel", Vector3(-22, 4.6, 0.5), Vector3(1.6, 2.4, 1.6), 6)
	_mesh(world, "UmmSaifDoor", Vector3(-15.96, 1.0, 2), Vector3(0.08, 2.0, 1.1), 10)
	# A few palms and the quarter's entrance.
	for p: Vector3 in [Vector3(12, 0, 6), Vector3(14, 0, -4), Vector3(-10, 0, 12), Vector3(9, 0, 13)]:
		_cylinder(world, "Palm", p + Vector3(0, 2.0, 0), 0.2, 4.0, 1)
		_mesh(world, "Fronds", p + Vector3(0, 4.1, 0), Vector3(2.0, 0.3, 2.0), 2)
	_mesh(world, "QuarterSign", Vector3(-3.6, 2.2, -11), Vector3(0.1, 0.6, 2.2), 5)
	var sign := Label3D.new()
	sign.name = "QuarterLabel"
	sign.text = "Fereej al-Bir — the Well quarter"
	sign.position = Vector3(-3.5, 3.0, -11)
	sign.pixel_size = 0.008
	sign.font_size = 48
	sign.outline_size = 12
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	world.add_child(sign)
	# The plots.
	for id: String in TownData.plot_ids():
		var v := PlotView.new()
		v.setup(TownData.plot(id))
		world.add_child(v)
		v.plot_pressed.connect(open_plot)
		v.crate_pressed.connect(open_crate)
		_views[id] = v
	falaj_view = FalajView.new()
	falaj_view.setup(_district)
	world.add_child(falaj_view)
	falaj_view.crate_pressed.connect(open_crate)
	_box(world, "PlanningBoard", _district.board_position + Vector3(0, 1.1, 0), Vector3(1.8, 1.2, 0.15), 1)
	var board := _interactable(_district.board_position + Vector3(0, 1.0, 0.6), "Hamdan's planning board (plan the falaj)")
	board.name = "PlanningBoardPoint"
	board.interacted.connect(func(_by: Node) -> void: open_planner())
	_hamdan = _figure(world, _district.board_position + Vector3(1.4, 0, 0.6), 3)
	_hamdan.name = "Hamdan"
	var htag := Label3D.new()
	htag.text = "Hamdan"
	htag.position = Vector3(0, 2.1, 0)
	htag.pixel_size = 0.005
	htag.font_size = 40
	htag.outline_size = 10
	htag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hamdan.add_child(htag)
	_juma = _figure(world, Vector3.ZERO, 5)
	_juma.name = "UstadJuma"
	var tag := Label3D.new()
	tag.text = "Ustad Juma"
	tag.position = Vector3(0, 2.1, 0)
	tag.pixel_size = 0.005
	tag.font_size = 40
	tag.outline_size = 10
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_juma.add_child(tag)
	_talk_point(_juma, "juma")
	_talk_point(_hamdan, "hamdan")
	_people = Node3D.new()
	_people.name = "People"
	world.add_child(_people)
	# M12: the quarter board, at the head of the street, and Al-Muhsin's blueprints.
	_box(world, "QuarterBoard", Vector3(5.0, 1.1, -9.0), Vector3(1.8, 1.4, 0.15), 3)
	var qb := _interactable(Vector3(5.0, 1.0, -8.4), "The quarter board (seal, people, checklist)")
	qb.name = "QuarterBoardPoint"
	qb.interacted.connect(func(_by: Node) -> void: open_quarter_board())
	majlis_room = MajlisRoom.new() # M13: inside the majlis, built away from the square
	majlis_room.position = MAJLIS_ROOM_AT
	world.add_child(majlis_room)
	majlis_room.sit_requested.connect(sit_with)
	majlis_room.leave_requested.connect(leave_majlis)
	overlay = BlueprintOverlay.new()
	overlay.setup(_district)
	world.add_child(overlay)


## A grey-box townsperson: a simple capsule with a head (placeholder until character art).
func _figure(parent: Node3D, at: Vector3, color: int) -> Node3D:
	var f := Node3D.new()
	f.name = "Townsperson"
	parent.add_child(f)
	f.global_position = at
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.3
	cap.height = 1.6
	body.mesh = cap
	body.position = Vector3(0, 0.8, 0)
	f.add_child(body)
	ToonMaterial.apply(body, PALETTE, color, true, GROUP)
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.2
	sph.height = 0.4
	head.mesh = sph
	head.position = Vector3(0, 1.8, 0)
	f.add_child(head)
	ToonMaterial.apply(head, PALETTE, 6, true, GROUP)
	return f


func _interactable(pos: Vector3, prompt: String) -> Interactable:
	var it := INTERACTABLE_SCENE.instantiate() as Interactable
	it.prompt_text = prompt
	it.position = pos
	add_child(it)
	return it


func _box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, index: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	parent.add_child(body)
	_mesh(body, "Mesh", Vector3.ZERO, size, index)
	return body


func _mesh(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, index: int) -> void:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	ToonMaterial.apply(mi, PALETTE, index, size.y > 0.2, GROUP)


func _cylinder(parent: Node3D, node_name: String, pos: Vector3, radius: float, height: float, index: int) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = radius
	cs.height = height
	shape.shape = cs
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	mi.mesh = cm
	body.add_child(mi)
	parent.add_child(body)
	ToonMaterial.apply(mi, PALETTE, index, true, GROUP)
