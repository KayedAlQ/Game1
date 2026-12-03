class_name QuarterBoard
extends CanvasLayer
## The Well quarter's board as a real bulletin board (M12 playtest, Kayed: "it looks busy… like in
## boxes or circles, a bulletin-board vibe"): a cork board with pinned paper cards and round name
## badges. Three pages — Overview (seal, water, people), Checklist (one note per item) and People (one
## card per resident; open a card to give them a home, work or a light role). Modal: PauseLock +
## InputMode MENU; Esc / (B) closes. Rules stay in ResidentRules / ChecklistRules / SealRules.

signal changed ## an assignment was made: the town re-checks the checklist and redraws
signal closed

const D: String = "fereej_al_bir"
const CORK: Color = Color(0.62, 0.45, 0.28)
const WOOD: Color = Color(0.33, 0.21, 0.12)
const PAPER: Color = Color(0.98, 0.95, 0.86)
const INK: Color = Color(0.2, 0.15, 0.12)
const FADED: Color = Color(0.45, 0.38, 0.32)
const GREEN: Color = Color(0.25, 0.55, 0.3)
const RED: Color = Color(0.72, 0.25, 0.2)
const PINS: Array[Color] = [Color(0.78, 0.22, 0.2), Color(0.2, 0.55, 0.62), Color(0.85, 0.65, 0.2), Color(0.35, 0.5, 0.25)]
const WORK_WORDS: Dictionary = {&"shop": "a shop", &"workshop": "a workshop", &"garden": "a garden",
	&"builder": "building", &"falaj_keeper": "keeping the falaj"}
const HOME_WORDS: Dictionary = {&"home": "a family house", &"elder_home": "an elder's house"}
const HOUSEHOLD_COLORS: Dictionary = {"juma": Color(0.75, 0.45, 0.25), "salem": Color(0.25, 0.5, 0.65),
	"hamdan": Color(0.4, 0.55, 0.3), "khalfan": Color(0.6, 0.35, 0.55)}

var page: String = "overview"
var person: String = "" ## the resident whose card is open on the People page
var _choice: String = "" ## "" | "home" | "work" | "role": the list open on a person's card
var _pause_token: int = 0
var _mode_token: int = 0
var _root: Control
var in_person: bool = false ## talking to `person` (assigning allowed), not reading the board
var _content: Control
var _status: Label
var _title: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 52
	_build()
	_root.visible = false


func is_open() -> bool:
	return _root.visible


## `face_to_face`: opened by talking to `who` (M12 playtest 3, Kayed: "we can see it on the board but
## talking to them we can assign"). Only then are a home, work, a trade or a role offered.
func open(at_page: String = "overview", who: String = "", face_to_face: bool = false) -> void:
	page = at_page
	person = who
	in_person = face_to_face and who != ""
	_choice = ""
	_status.text = ""
	if not is_open():
		_root.visible = true
		_pause_token = PauseLock.acquire(get_tree())
		_mode_token = InputMode.push(InputMode.MENU)
	refresh()


func close() -> void:
	if not is_open():
		return
	_root.visible = false
	_release()
	closed.emit()


func status_text() -> String:
	return _status.text


## Every text on the board now (tests read the cards through this).
func texts() -> PackedStringArray:
	var out: PackedStringArray = []
	_collect(_content, out)
	return out


## Presses the first enabled button whose text contains `part` (tests). False if none.
func press(part: String) -> bool:
	for b: Button in _buttons(_root):
		if not b.disabled and b.visible and (b.text.contains(part) or String(b.get_meta("label", "")).contains(part)):
			b.pressed.emit()
			return true
	return false


func _exit_tree() -> void:
	_release()


func _release() -> void:
	if _mode_token != 0:
		InputMode.release(_mode_token)
		_mode_token = 0
	if _pause_token != 0:
		PauseLock.release(get_tree(), _pause_token)
		_pause_token = 0


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		if page == "people" and person != "" and _choice != "":
			_choice = ""
			refresh()
		elif page == "people" and person != "" and in_person:
			close() # the talk ends
		elif page == "people" and person != "":
			person = ""
			refresh()
		else:
			close()


# --- pages -------------------------------------------------------------------------------------------

func refresh() -> void:
	for c in _content.get_children():
		c.name = String(c.name) + "_old"
		c.queue_free()
	match page:
		"checklist":
			_checklist_page()
		"people":
			if person == "":
				_people_page()
			else:
				_person_page()
		_:
			_overview_page()
	var first: Control = _first_focusable(_content)
	if first:
		first.grab_focus()


func _overview_page() -> void:
	var st: Dictionary = GameState.data
	var s: Dictionary = SealRules.compute(st, D)
	var row := _hbox(_content, 28)
	var seal := _card(row, 0, Vector2(440, 300), -1.5)
	_text(seal, "SEAL", 18, FADED)
	_text(seal, str(s["number"]), 84, INK)
	_text(seal, s["word"], 30, _seal_color(int(s["number"])))
	_bar(seal, float(s["number"]) / 100.0, _seal_color(int(s["number"])))
	var water := _card(row, 1, Vector2(440, 300), 1.0)
	_text(water, "WATER", 18, FADED)
	_text(water, "%d / %d" % [s["watered"], s["needing"]], 64, INK)
	_text(water, "buildings watered", 22, FADED)
	_bar(water, float(s["watered"]) / float(maxi(int(s["needing"]), 1)), Color(0.25, 0.5, 0.8))
	var people := _card(row, 2, Vector2(440, 300), -0.8)
	_text(people, "PEOPLE", 18, FADED)
	_text(people, str(s["present"]), 64, INK)
	_text(people, "%d with a home · %d need work" % [s["housed"], s["jobless"]], 22, FADED)
	var row2 := _hbox(_content, 28)
	var waiting := _card(row2, 3, Vector2(660, 190), 0.7)
	_text(waiting, "WAITING FOR A HOME", 18, FADED)
	_badges(waiting, ResidentRules.unhoused(st), "Nobody — everyone has a home.")
	var work := _card(row2, 0, Vector2(660, 190), -0.6)
	_text(work, "LOOKING FOR WORK", 18, FADED)
	_badges(work, ResidentRules.jobless(st), "Nobody — everyone who can work has work.")


func _checklist_page() -> void:
	var st: Dictionary = GameState.data
	var ctx: Dictionary = ChecklistRules.context(st, D)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 22)
	_content.add_child(grid)
	var n: int = 0
	for it: ChecklistItemDef in ResidentData.items(D):
		if not ChecklistRules.appeared(st, it):
			continue
		var ticked: bool = ChecklistRules._ticked(st, it, ctx)
		var once: bool = st["town"]["checklist_done"].has(String(it.id))
		var note := _card(grid, n, Vector2(330, 150), [-1.2, 0.8, -0.4, 1.1][n % 4])
		n += 1
		var head := _hbox(note, 8)
		_text(head, {&"wish": "WISH", &"need": "THE QUARTER NEEDS", &"story": "STORY", &"hidden": "HIDDEN"}[it.kind], 15, FADED)
		if it.kind == &"wish":
			_badge(head, String(it.resident_id), 26)
			_text(head, ResidentData.name_of(String(it.resident_id)), 16, INK)
		var body := _text(note, ChecklistRules.display_text(st, it), 19, INK if ChecklistRules.revealed(st, it) else FADED)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(300, 0)
		var stamp: String = "✓ done" if ticked else ("lost — fix it to win it back" if once else "")
		if stamp != "":
			_text(note, stamp, 17, GREEN if ticked else RED)


func _people_page() -> void:
	var st: Dictionary = GameState.data
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 22)
	_content.add_child(grid)
	var n: int = 0
	for id: String in ResidentRules.present(st):
		var home: String = ResidentRules.home_of(st, id)
		var card := _card_button(grid, n, Vector2(340, 170), [-1.0, 0.6, -0.3, 0.9][n % 4], ResidentData.name_of(id),
			func() -> void: _open_person(id))
		n += 1
		var top := _hbox(card, 12)
		_badge(top, id, 48)
		var names := VBoxContainer.new()
		names.mouse_filter = Control.MOUSE_FILTER_IGNORE
		names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		names.add_theme_constant_override("separation", 0)
		top.add_child(names)
		_text(names, ResidentData.name_of(id), 22, INK)
		_line(_text(names, ResidentData.resident(id).craft_line, 15, FADED))
		_line(_text(card, "⌂ " + (TownRules.building_name(TownRules.built_on(st, home)) if home != "" else "no home yet"), 16,
			INK if home != "" else RED))
		var r: ResidentDef = ResidentData.resident(id)
		var job: String = ResidentRules.job_of(st, id)
		if r.work_type != &"" and job == "":
			_line(_text(card, "needs work · suits " + String(WORK_WORDS.get(r.work_type, r.work_type)), 16, RED))
		else:
			_line(_text(card, ResidentRules.doing(st, id), 16, FADED))


func _person_page() -> void:
	var st: Dictionary = GameState.data
	var r: ResidentDef = ResidentData.resident(person)
	var row := _hbox(_content, 30)
	var card := _card(row, 1, Vector2(620, 560), -0.8)
	var top := _hbox(card, 14)
	_badge(top, person, 84)
	var names := VBoxContainer.new()
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(names)
	_text(names, r.display_name, 34, INK)
	_text(names, r.craft_line, 20, FADED)
	_text(card, r.about, 18, INK).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Their profile (Kayed: "what job works for them is on their profile"): what suits them.
	var prof := _hbox(card, 10)
	if r.work_type != &"":
		_tag(prof, "Suits work: " + String(WORK_WORDS.get(r.work_type, r.work_type)))
	elif r.life_stage == &"child":
		_tag(prof, "A child: no work — maybe an apprentice")
	else:
		_tag(prof, "An elder: no work — maybe a storyteller")
	_tag(prof, "Home: " + String(HOME_WORDS.get(r.home_type, r.home_type)))
	if not r.likes.is_empty():
		var likes: PackedStringArray = []
		for l: StringName in r.likes:
			likes.append("water at the door" if l == &"water" else String(l).replace("_", " "))
		_tag(card, "Likes living near: " + ", ".join(likes))
	var home: String = ResidentRules.home_of(st, person)
	_text(card, "⌂ Home: " + (TownRules.building_name(TownRules.built_on(st, home)) if home != "" else "none yet"), 20, INK)
	_text(card, "✦ " + ResidentRules.doing(st, person), 20, INK)
	var wish: String = ChecklistRules.active_wish(st, person)
	if wish != "":
		var done: bool = ChecklistRules.is_ticked(st, wish)
		_text(card, "Wishes for: %s%s" % [ResidentData.item(wish).text, "  ✓" if done else ""], 19, GREEN if done else INK).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text(card, "Bond: " + BondRules.view_text(st, person), 18, FADED) # M13: word + number + to the next tier
	var actions := _hbox(card, 10)
	if not in_person:
		# The board only reads (M12 playtest 3): homes, work and roles are given face to face.
		_text(card, "To give %s a home or work, find them and talk to them: %s." % [r.display_name, _where(st, person)],
			18, FADED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_paper_button(actions, "Back", func() -> void:
			person = ""
			refresh())
		return
	_paper_button(actions, "Choose a home", func() -> void: _choose("home"))
	if String(r.work_type) in ResidentRules.LEAD_JOBS:
		var trade: String = "the quarter's builder" if r.work_type == &"builder" else "the quarter's falaj keeper"
		if ResidentRules.lead_at_work(st, person):
			_text(card, "Works as " + trade + ".", 18, GREEN)
		else:
			_paper_button(actions, "Ask him to be " + trade, func() -> void:
				_do(ResidentRules.set_job(st, person, String(r.work_type)), "%s agrees to be %s." % [r.display_name, trade]))
	elif ResidentRules.needs_job(r):
		_paper_button(actions, "Choose work", func() -> void: _choose("work"))
	elif r.life_stage != &"adult":
		_paper_button(actions, "Choose a role", func() -> void: _choose("role"))
	_paper_button(actions, "Goodbye", close)
	if _choice != "":
		var list := _card(row, 2, Vector2(620, 560), 0.9)
		_choice_list(list)


func _choice_list(list: Control) -> void:
	var st: Dictionary = GameState.data
	var r: ResidentDef = ResidentData.resident(person)
	match _choice:
		"home":
			_text(list, "A HOME FOR " + r.display_name.to_upper(), 18, FADED)
			for plot: String in TownData.plot_ids():
				var def: BuildingDef = _building(st, plot)
				if def == null or not def.category in ResidentRules.HOME_CATEGORIES:
					continue
				var n: int = ResidentRules.occupants(st, plot).size()
				var here: bool = ResidentRules.home_of(st, person) == plot
				var b := _paper_button(list, "%s  %d/%d%s" % [def.display_name, n, def.housing_slots, "  · suits" if def.category == r.home_type else ""],
					func() -> void: _do(ResidentRules.set_home(st, person, plot), "%s moves in." % r.display_name))
				b.disabled = here or n >= def.housing_slots
			if ResidentRules.home_of(st, person) != "":
				_paper_button(list, "Move out", func() -> void: _do(ResidentRules.set_home(st, person, ""), "%s has no home now." % r.display_name))
		"work":
			_text(list, "WORK FOR " + r.display_name.to_upper(), 18, FADED)
			var any: bool = false
			for plot: String in TownData.plot_ids():
				var def: BuildingDef = _building(st, plot)
				if def == null or not def.category in ResidentRules.WORK_CATEGORIES or def.work_slots <= 0:
					continue
				any = true
				var n: int = ResidentRules.workers(st, plot).size()
				var here: bool = ResidentRules.job_of(st, person) == plot
				var b := _paper_button(list, "%s  %d/%d%s" % [def.display_name, n, def.work_slots, "  · their trade" if def.category == r.work_type else ""],
					func() -> void: _do(ResidentRules.set_job(st, person, plot), "%s starts work." % r.display_name))
				b.disabled = here or n >= def.work_slots
			if not any:
				_text(list, "No workplaces yet. Build a shop, a workshop or a garden.", 18, FADED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if ResidentRules.job_of(st, person) != "":
				_paper_button(list, "Leave this work", func() -> void: _do(ResidentRules.set_job(st, person, ""), "%s has no work now." % r.display_name))
		"role":
			_text(list, "A LIGHT ROLE (optional)", 18, FADED)
			for role: String in ResidentRules.ROLES:
				if ResidentRules.ROLES[role] != r.life_stage:
					continue
				var b := _paper_button(list, "The quarter's " + role,
					func() -> void: _do(ResidentRules.set_role(st, person, role), "%s is the quarter's %s." % [r.display_name, role]))
				b.disabled = ResidentRules.role_of(st, person) == role
			if ResidentRules.role_of(st, person) != "":
				_paper_button(list, "No role", func() -> void: _do(ResidentRules.set_role(st, person, ""), "Done."))


## Where to find someone in town (matches where al_nadra.gd stands them).
func _where(st: Dictionary, id: String) -> String:
	if id == "juma":
		return "at the site he's building, or by his door"
	if id == "hamdan":
		return "by his planning board, or at the channel he's digging"
	var home: String = ResidentRules.home_of(st, id)
	if home != "":
		return "by the door of the " + TownRules.building_name(TownRules.built_on(st, home)).to_lower()
	return "waiting in the square"


func _open_person(id: String) -> void:
	person = id
	_choice = ""
	refresh()


func _choose(what: String) -> void:
	_choice = what
	refresh()


func _do(why: String, done: String) -> void:
	if why == "":
		_choice = ""
		changed.emit()
	refresh()
	_status.text = why if why != "" else done


# --- building blocks -------------------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var board := PanelContainer.new()
	board.set_anchors_preset(Control.PRESET_CENTER)
	board.custom_minimum_size = Vector2(1600, 900)
	board.position = Vector2(-800, -450)
	var bs := StyleBoxFlat.new()
	bs.bg_color = CORK
	bs.border_color = WOOD
	bs.set_border_width_all(14)
	bs.set_corner_radius_all(10)
	bs.shadow_color = Color(0, 0, 0, 0.5)
	bs.shadow_size = 16
	bs.set_content_margin_all(26)
	board.add_theme_stylebox_override("panel", bs)
	_root.add_child(board)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	board.add_child(col)
	var header := _hbox(col, 16)
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", _paper_style(PAPER, 4))
	header.add_child(strip)
	_title = Label.new()
	_title.text = "Fereej al-Bir — the Well quarter"
	_title.add_theme_font_size_override("font_size", 30)
	_title.add_theme_color_override("font_color", INK)
	strip.add_child(_title)
	for tab: Array in [["overview", "Overview"], ["checklist", "Checklist"], ["people", "People"]]:
		var key: String = tab[0]
		var b := _paper_button(header, tab[1], func() -> void:
			page = key
			person = ""
			in_person = false
			_choice = ""
			_status.text = ""
			refresh())
		b.set_meta("label", "tab:" + key)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_paper_button(header, "Close", close)
	_content = VBoxContainer.new()
	(_content as VBoxContainer).add_theme_constant_override("separation", 26)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_content)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 22)
	_status.add_theme_color_override("font_color", PAPER)
	col.add_child(_status)
	var hint := Label.new()
	hint.text = "Click a card · Esc / (B) back"
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.95, 0.88, 0.75))
	col.add_child(hint)


func _paper_style(bg: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = Color(0.78, 0.68, 0.5)
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 5
	s.shadow_offset = Vector2(2, 3)
	s.set_content_margin_all(14)
	return s


## A pinned paper card (a VBox inside a paper panel, tilted a little, with a pin at the top).
func _card(parent: Control, pin: int, size: Vector2, tilt: float) -> VBoxContainer:
	# A plain Control holds the paper and its pin side by side: a container would stretch the pin.
	var holder := Control.new()
	holder.custom_minimum_size = size
	holder.rotation_degrees = tilt
	holder.pivot_offset = size * 0.5
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _paper_style(PAPER, 6))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	_pin(holder, pin, size)
	return box


## A card that is also a button (People page): click or press (A) on it.
func _card_button(parent: Control, pin: int, size: Vector2, tilt: float, label: String, cb: Callable) -> VBoxContainer:
	var b := Button.new()
	b.custom_minimum_size = size
	b.rotation_degrees = tilt
	b.pivot_offset = size * 0.5
	b.set_meta("label", label)
	var normal := _paper_style(PAPER, 6)
	var hover := _paper_style(Color(1.0, 0.98, 0.9), 6)
	hover.border_color = Color(0.85, 0.6, 0.2)
	hover.set_border_width_all(4)
	for state: String in ["normal", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.pressed.connect(cb)
	parent.add_child(b)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(14, 12)
	box.size = size - Vector2(28, 24)
	b.add_child(box)
	_pin(b, pin, size)
	return box


func _pin(parent: Control, pin: int, size: Vector2) -> void:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = PINS[pin % PINS.size()]
	s.set_corner_radius_all(9)
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 3
	p.add_theme_stylebox_override("panel", s)
	p.size = Vector2(18, 18)
	p.position = Vector2(size.x * 0.5 - 9, -6)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)


## A round badge with a person's initial, coloured by household.
func _badge(parent: Control, id: String, d: int) -> void:
	var r: ResidentDef = ResidentData.resident(id)
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = HOUSEHOLD_COLORS.get(String(r.household) if r else "", Color(0.55, 0.45, 0.4))
	s.set_corner_radius_all(d / 2)
	s.border_color = PAPER
	s.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = Vector2(d, d)
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN # stays a circle inside rows
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	var l := Label.new()
	l.text = ResidentData.name_of(id).replace("Ustad ", "").left(1)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", int(d * 0.5))
	l.add_theme_color_override("font_color", PAPER)
	p.add_child(l)


## A row of name badges (circles), or a line when there's nobody.
func _badges(card: Control, ids: Array[String], none: String) -> void:
	if ids.is_empty():
		_text(card, none, 20, GREEN)
		return
	var row := _hbox(card, 14)
	for id: String in ids:
		var cell := VBoxContainer.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(cell)
		_badge(cell, id, 54)
		var l := _text(cell, ResidentData.name_of(id).replace("Ustad ", ""), 15, INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## One line that never spills off its card ("…" when too long).
func _line(l: Label) -> Label:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size = Vector2(10, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## A small paper tag (rounded box) with a line of profile text.
func _tag(parent: Control, text: String) -> void:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.93, 0.86, 0.7)
	s.set_corner_radius_all(12)
	s.set_content_margin_all(8)
	s.content_margin_left = 12
	s.content_margin_right = 12
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	_text(p, text, 16, INK)


func _bar(card: Control, frac: float, color: Color) -> void:
	var back := Panel.new()
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(0.85, 0.8, 0.7)
	bs.set_corner_radius_all(6)
	back.add_theme_stylebox_override("panel", bs)
	back.custom_minimum_size = Vector2(380, 14)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(back)
	var fill := Panel.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = color
	fs.set_corner_radius_all(6)
	fill.add_theme_stylebox_override("panel", fs)
	fill.size = Vector2(380.0 * clampf(frac, 0.0, 1.0), 14)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(fill)


func _paper_button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.55, 0.5))
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_focus_color", INK)
	var normal := _paper_style(PAPER, 5)
	normal.set_content_margin_all(10)
	var hover := _paper_style(Color(1.0, 0.92, 0.7), 5)
	hover.set_content_margin_all(10)
	var off := _paper_style(Color(0.88, 0.85, 0.78), 5)
	off.set_content_margin_all(10)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("disabled", off)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _text(parent: Control, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _hbox(parent: Control, sep: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(h)
	return h


func _building(st: Dictionary, plot: String) -> BuildingDef:
	var b: String = TownRules.built_on(st, plot)
	return TownData.building(b) if b != "" else null


func _seal_color(n: int) -> Color:
	if n >= 75:
		return GREEN
	if n >= 50:
		return Color(0.55, 0.55, 0.2)
	if n >= 25:
		return Color(0.8, 0.5, 0.15)
	return RED


func _collect(n: Node, out: PackedStringArray) -> void:
	if n.is_queued_for_deletion():
		return
	if n is Label:
		out.append((n as Label).text)
	elif n is Button and (n as Button).text != "":
		out.append((n as Button).text)
	for c in n.get_children():
		_collect(c, out)


func _buttons(n: Node) -> Array[Button]:
	var out: Array[Button] = []
	if n.is_queued_for_deletion():
		return out
	if n is Button:
		out.append(n)
	for c in n.get_children():
		out.append_array(_buttons(c))
	return out


func _first_focusable(n: Node) -> Control:
	for b: Button in _buttons(n):
		if not b.disabled:
			return b
	return null
