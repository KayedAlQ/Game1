class_name FalajPlanner
extends Node3D
## Hamdan's planner (M11, design/gdd/falaj-routing.md R6): an overhead view of the Well quarter's
## falaj grid. Hold the action button and move (mouse or stick/keys) to drag a channel; release to
## plan it as one job (free). [B]/(Y) opens the piece list at the cursor (gate / cistern / plain,
## remove, the word…), [Z]/(X) undoes the last stroke, wheel/D-pad zooms, Esc closes.
## Modal: PauseLock + InputMode MENU while open; it runs while the tree is paused.

signal changed ## something was planned, changed or removed: the town redraws
signal closed
signal word_requested(job_key: String) ## "Give Hamdan the word…" (the town shows its helper page)

const STEP_REPEAT: float = 0.14 ## seconds between cursor steps while a direction is held
const ZOOM_MIN: float = 12.0
const ZOOM_MAX: float = 40.0
const CURSOR_COLOR: int = 5 ## brass
const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")

var district: DistrictDef
var menu: TownMenu
var cursor: Vector2i = Vector2i(7, 30)
var _open: bool = false
var _pause_token: int = 0
var _mode_token: int = 0
var _camera: Camera3D
var _previous_camera: Camera3D
var _height: float = 24.0
## Where the camera looks. Keys/stick: it follows the cursor. Mouse: it stays put (so the ground never
## slides under a still mouse — M11 self-playtest) and pans when the mouse nears a screen edge.
var _view: Vector3
var _follow: bool = true
var _mouse: Vector2 = Vector2(-1, -1) ## the last pointer position the planner was told about
const EDGE_PX: float = 28.0
const EDGE_PAN: float = 14.0 ## m/s
var _cursor_node: Node3D
var _ghost: Node3D
var _path: Array[Vector2i] = []
var _dragging: bool = false
var _erasing: bool = false
var _erased: int = 0
var _undo: Array = [] ## [{key, joined: [[owner, cell, old_mask]]}]
var _repeat: float = 0.0
var _hud: CanvasLayer
var _title: Label
var _info: Label
var _status: Label


func setup(d: DistrictDef, town_menu: TownMenu) -> void:
	district = d
	menu = town_menu
	if not d.falaj_heads.is_empty():
		cursor = d.falaj_heads[0] + Vector2i(0, -2)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_camera = Camera3D.new()
	_camera.name = "PlannerCamera"
	_camera.fov = 50.0
	add_child(_camera)
	_cursor_node = Node3D.new()
	_cursor_node.name = "Cursor"
	add_child(_cursor_node)
	for s: Array in [[Vector3(0, 0, -0.95), Vector3(2.0, 0.08, 0.12)], [Vector3(0, 0, 0.95), Vector3(2.0, 0.08, 0.12)],
			[Vector3(-0.95, 0, 0), Vector3(0.12, 0.08, 2.0)], [Vector3(0.95, 0, 0), Vector3(0.12, 0.08, 2.0)]]:
		_box(_cursor_node, "Edge", s[0] + Vector3(0, 0.25, 0), s[1], CURSOR_COLOR)
	_ghost = Node3D.new()
	_ghost.name = "Ghost"
	add_child(_ghost)
	_build_hud()
	_cursor_node.visible = false
	_hud.visible = false


func is_open() -> bool:
	return _open


func open() -> void:
	if _open:
		return
	_open = true
	_undo.clear()
	_previous_camera = get_viewport().get_camera_3d()
	_follow = true
	_mouse = Vector2(-1, -1)
	_view = FalajGrid.cell_center(district, cursor)
	_place_camera(true)
	_camera.current = true
	_cursor_node.visible = true
	_hud.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pause_token = PauseLock.acquire(get_tree())
	_mode_token = InputMode.push(InputMode.MENU)
	set_status("")
	_update_cursor()


func close() -> void:
	if not _open:
		return
	_open = false
	_dragging = false
	_path.clear()
	_draw_ghost()
	_cursor_node.visible = false
	_hud.visible = false
	_camera.current = false
	if is_instance_valid(_previous_camera):
		_previous_camera.current = true
	_release()
	closed.emit()


func _exit_tree() -> void:
	_release()


func _release() -> void:
	if _mode_token != 0:
		InputMode.release(_mode_token)
		_mode_token = 0
	if _pause_token != 0:
		PauseLock.release(get_tree(), _pause_token)
		_pause_token = 0


func set_status(text: String) -> void:
	_status.text = text


func status_text() -> String:
	return _status.text


func info_text() -> String:
	return _info.text


# --- the stroke (also driven by tests) ------------------------------------------------------------

func set_cursor(c: Vector2i) -> void:
	c = Vector2i(clampi(c.x, 0, district.grid_size.x - 1), clampi(c.y, 0, district.grid_size.y - 1))
	if c == cursor:
		return
	var from: Vector2i = cursor
	cursor = c
	if _dragging:
		_extend_path(from, c)
	elif _erasing:
		_erase_between(from, c)
	_update_cursor()


func begin_drag() -> void:
	_dragging = true
	_path = [cursor]
	_draw_ghost()


## Releases the drag: the path becomes one planned job (free). Returns {reason, key}.
func end_drag() -> Dictionary:
	if not _dragging:
		return {"reason": "", "key": ""}
	_dragging = false
	var path: Array[Vector2i] = _path.duplicate()
	_path.clear()
	_draw_ghost()
	if path.size() < 2:
		_update_cursor()
		return {"reason": "", "key": ""} # a tap, not a stroke
	var r: Dictionary = FalajRules.plan_stroke(GameState.data, String(district.id), path)
	if r["reason"] != "":
		set_status(r["reason"])
	else:
		_undo.append({"key": r["key"], "joined": r.get("joined", [])})
		var pl: Dictionary = GameState.data["town"]["plans"][r["key"]]
		set_status("Planned: %s — %s. Its site crate is at the start." % [TownRules.job_name(pl), BuildRules.cost_text(TownRules.job_cost(pl))])
		changed.emit()
	_update_cursor()
	return r


## Hold erase ([right mouse]/[X]/(LB)) and move: planned channel under the cursor is rubbed out as
## you go (M11 playtest). Dug and finished channel is left alone.
func begin_erase() -> void:
	if _dragging:
		return
	_erasing = true
	_erased = 0
	_erase_cell(cursor)


func end_erase() -> void:
	if not _erasing:
		return
	_erasing = false
	if _erased > 0:
		set_status("Erased %d planned piece%s." % [_erased, "" if _erased == 1 else "s"])
	_update_cursor()


func _erase_between(from: Vector2i, to: Vector2i) -> void:
	var c: Vector2i = from
	while c != to:
		c += Vector2i(signi(to.x - c.x), 0) if c.x != to.x else Vector2i(0, signi(to.y - c.y))
		_erase_cell(c)


func _erase_cell(c: Vector2i) -> void:
	var id: String = FalajGrid.cell_id(c)
	var claimed: Dictionary = FalajRules.claimed_cells(GameState.data, String(district.id))
	if not claimed.has(id):
		return
	var why: String = FalajRules.erase_planned(GameState.data, String(district.id), [id])
	if why == "":
		_erased += 1
		changed.emit()
	else:
		set_status(why)


## Undoes the last stroke of this visit (if not started): its crate back in full, branches unjoined.
func undo() -> String:
	while not _undo.is_empty():
		var u: Dictionary = _undo.pop_back()
		var key: String = u["key"]
		if not GameState.data["town"]["plans"].has(key):
			continue
		TownRules.cancel_plan(GameState.data, key)
		FalajRules.unjoin(GameState.data, u["joined"])
		set_status("Undone.")
		changed.emit()
		_update_cursor()
		return ""
	set_status("Nothing to undo.")
	return "Nothing to undo."


## Adds cells from `from` to `to` one step at a time (a fast mouse skips cells), and steps back
## when the cursor returns to the previous cell.
func _extend_path(from: Vector2i, to: Vector2i) -> void:
	var c: Vector2i = from
	while c != to:
		var step: Vector2i = Vector2i(signi(to.x - c.x), 0) if c.x != to.x else Vector2i(0, signi(to.y - c.y))
		c += step
		if _path.size() >= 2 and _path[_path.size() - 2] == c:
			_path.pop_back()
		elif not _path.has(c):
			_path.append(c)
	_draw_ghost()


# --- the piece list ([B]/(Y)) --------------------------------------------------------------------

func open_piece_menu() -> void:
	var st: Dictionary = GameState.data
	var did: String = String(district.id)
	var id: String = FalajGrid.cell_id(cursor)
	var claimed: Dictionary = FalajRules.claimed_cells(st, did)
	var items: Array = []
	var title: String = "This spot"
	if claimed.has(id) and st["town"]["plans"].has(claimed[id]):
		var key: String = claimed[id]
		var pl: Dictionary = st["town"]["plans"][key]
		title = "Planned: " + TownRules.job_name(pl)
		var straight: bool = FalajGrid.kind_of({"k": "s", "o": int(pl["falaj"]["cells"][id]["o"])}) == "straight"
		for k: Array in [["s", "Plain channel"], ["g", "Sluice gate"], ["c", "Cistern"]]:
			var kk: String = k[0]
			var no_gate: bool = kk == "g" and not straight
			items.append({"text": k[1] + (" — only on a straight run" if no_gate else ""), "disabled": no_gate,
				"cb": func() -> void: _after(FalajRules.set_kind(st, key, id, kk), "Changed.")})
		if not key in st["town"]["queue"]:
			items.append({"text": "Give Hamdan the word…", "cb": func() -> void:
				menu.close()
				word_requested.emit(key)})
		items.append({"text": "Remove this piece", "cb": func() -> void:
			_after(FalajRules.erase_planned(st, did, [id]), "Removed from the plan.")})
		items.append({"text": "Delete this whole channel (its crate goes back to the storeroom)", "cb": func() -> void:
			TownRules.cancel_plan(st, key)
			_after("", "Deleted.")})
	elif claimed.has(id):
		var key2: String = claimed[id]
		title = "Being dug: " + TownRules.job_name(st["town"]["works"][key2])
		items.append({"text": "Stop digging (half the materials back to the storeroom)", "cb": func() -> void:
			var r: Dictionary = TownRules.cancel_build(st, key2)
			_after(r["reason"], "Stopped. Back to the storeroom: %s." % BuildRules.cost_text(r["refund"]))})
	elif FalajRules.pieces(st, did).has(id):
		var piece: Dictionary = FalajRules.pieces(st, did)[id]
		var kind: String = FalajGrid.kind_of(piece)
		title = "Finished " + {"end": "channel", "straight": "channel", "corner": "channel"}.get(kind, kind)
		if kind == "gate":
			var shut: bool = FalajRules.is_closed(st, did, id)
			items.append({"text": "Open the gate" if shut else "Close the gate", "cb": func() -> void:
				_after(FalajRules.toggle_gate(st, did, id), "The gate is %s." % ("open" if shut else "closed"))})
		if kind == "straight":
			items.append({"text": "Make a sluice gate here (a small job)", "cb": func() -> void:
				var r: Dictionary = FalajRules.plan_change(st, did, id, "g")
				_after(r["reason"], "Planned: a sluice gate. Fill its crate and give Hamdan the word.")})
		if kind != "cistern":
			items.append({"text": "Make a cistern here (a small job)", "cb": func() -> void:
				var r: Dictionary = FalajRules.plan_change(st, did, id, "c")
				_after(r["reason"], "Planned: a cistern. Fill its crate and give Hamdan the word.")})
		items.append({"text": "Remove this stretch (half back to the storeroom)", "cb": func() -> void:
			var r: Dictionary = FalajRules.remove_stretch(st, did, id)
			_after(r["reason"], "Removed. Back to the storeroom: %s." % BuildRules.cost_text(r["refund"]))})
	else:
		set_status("Nothing here to change. Hold the action button and move to lay a channel.")
		return
	items.append({"text": "Back", "cb": menu.close})
	menu.show_page(title, "", items)


func _after(reason: String, done: String) -> void:
	menu.close()
	set_status(reason if reason != "" else done)
	if reason == "":
		changed.emit()
	_update_cursor()


# --- input ------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not _open or (menu and menu.is_open()):
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
		return
	if event is InputEventMouseMotion:
		_follow = false # the mouse aims; the camera holds still
		_mouse = (event as InputEventMouseMotion).position
		var c: Vector2i = _cell_under_mouse(_mouse)
		if FalajGrid.in_grid(district, c):
			set_cursor(c)
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		begin_drag()
	elif event.is_action_released("interact"):
		get_viewport().set_input_as_handled()
		end_drag()
	elif event.is_action_pressed("erase"):
		get_viewport().set_input_as_handled()
		begin_erase()
	elif event.is_action_released("erase"):
		get_viewport().set_input_as_handled()
		end_erase()
	elif event.is_action_pressed("build"):
		get_viewport().set_input_as_handled()
		open_piece_menu()
	elif event.is_action_pressed("undo"):
		get_viewport().set_input_as_handled()
		undo()
	elif event.is_action_pressed("cam_zoom_in"):
		_height = clampf(_height - 3.0, ZOOM_MIN, ZOOM_MAX)
	elif event.is_action_pressed("cam_zoom_out"):
		_height = clampf(_height + 3.0, ZOOM_MIN, ZOOM_MAX)
	else:
		var d: Vector2i = _step_dir(event)
		if d != Vector2i.ZERO:
			get_viewport().set_input_as_handled()
			_repeat = STEP_REPEAT * 2.0
			_follow = true
			set_cursor(cursor + d)


func _process(delta: float) -> void:
	if not _open:
		return
	if not _follow and not (menu and menu.is_open()):
		_edge_pan(delta)
	_place_camera(false, delta)
	if menu and menu.is_open():
		return
	var held: Vector2i = _held_dir()
	if held == Vector2i.ZERO:
		_repeat = 0.0
		return
	_repeat -= delta
	if _repeat <= 0.0:
		_repeat = STEP_REPEAT
		_follow = true
		set_cursor(cursor + held)


## Mouse mode: pan when the pointer is near an edge, and keep the cursor on the cell under it.
func _edge_pan(delta: float) -> void:
	var m: Vector2 = _mouse
	if m.x < 0.0:
		return
	var size: Vector2 = get_viewport().get_visible_rect().size
	var pan: Vector3 = Vector3.ZERO
	if m.x < EDGE_PX:
		pan.x -= 1.0
	elif m.x > size.x - EDGE_PX:
		pan.x += 1.0
	if m.y < EDGE_PX:
		pan.z -= 1.0
	elif m.y > size.y - EDGE_PX:
		pan.z += 1.0
	if pan == Vector3.ZERO:
		return
	_view += pan.normalized() * EDGE_PAN * delta
	_place_camera(true)
	var c: Vector2i = _cell_under_mouse(m)
	if FalajGrid.in_grid(district, c):
		set_cursor(c)


## Up the screen = up the quarter (+j).
func _step_dir(event: InputEvent) -> Vector2i:
	if event.is_action_pressed("move_forward"):
		return Vector2i(0, 1)
	if event.is_action_pressed("move_back"):
		return Vector2i(0, -1)
	if event.is_action_pressed("move_left"):
		return Vector2i(-1, 0)
	if event.is_action_pressed("move_right"):
		return Vector2i(1, 0)
	return Vector2i.ZERO


func _held_dir() -> Vector2i:
	if Input.is_action_pressed("move_forward"):
		return Vector2i(0, 1)
	if Input.is_action_pressed("move_back"):
		return Vector2i(0, -1)
	if Input.is_action_pressed("move_left"):
		return Vector2i(-1, 0)
	if Input.is_action_pressed("move_right"):
		return Vector2i(1, 0)
	return Vector2i.ZERO


func _cell_under_mouse(screen: Vector2) -> Vector2i:
	var from: Vector3 = _camera.project_ray_origin(screen)
	var dir: Vector3 = _camera.project_ray_normal(screen)
	if absf(dir.y) < 0.001:
		return FalajGrid.NONE
	var t: float = -from.y / dir.y
	if t < 0.0:
		return FalajGrid.NONE
	return FalajGrid.cell_at(district, from + dir * t)


# --- view ---------------------------------------------------------------------------------------------

func _place_camera(snap: bool, delta: float = 0.0) -> void:
	if _follow:
		_view = FalajGrid.cell_center(district, cursor)
	var target: Vector3 = _view
	var want: Vector3 = target + Vector3(0, _height, _height * 0.45)
	_camera.global_position = want if snap else _camera.global_position.lerp(want, clampf(delta * 6.0, 0.0, 1.0))
	_camera.look_at(_camera.global_position + (target - want).normalized(), Vector3.UP)


func _update_cursor() -> void:
	_cursor_node.global_position = FalajGrid.cell_center(district, cursor)
	_title.text = "Hamdan's planner — " + FalajRules.head_summary(GameState.data, String(district.id))
	_info.text = FalajRules.describe_cell(GameState.data, String(district.id), cursor)


func _draw_ghost() -> void:
	for c in _ghost.get_children():
		c.queue_free()
	for c: Vector2i in _path:
		_box(_ghost, "GhostCell", FalajGrid.cell_center(district, c) + Vector3(0, 0.22, 0), Vector3(1.3, 0.08, 1.3), CURSOR_COLOR)


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 40
	add_child(_hud)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 150) # below the F3 debug readout (base 1920×1080 coordinates)
	panel.custom_minimum_size = Vector2(560, 0)
	_hud.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	box.add_child(_title)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(540, 0)
	_info.add_theme_font_size_override("font_size", 18)
	box.add_child(_info)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(540, 0)
	_status.add_theme_font_size_override("font_size", 18)
	_status.add_theme_color_override("font_color", Color(0.98, 0.85, 0.5))
	box.add_child(_status)
	var help := Label.new()
	help.text = "Hold [E]/(A) and move: lay a channel · hold [right mouse]/[X]/(LB): erase planned channel · [B]/(Y) gate, cistern, remove… · [Z]/(X) undo · wheel/D-pad zoom · Esc/(B) close"
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size = Vector2(540, 0)
	help.add_theme_font_size_override("font_size", 14)
	box.add_child(help)


func _box(parent: Node3D, n: String, pos: Vector3, size: Vector3, color: int) -> void:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	ToonMaterial.apply(mi, PALETTE, color, false, &"town")
