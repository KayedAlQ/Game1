class_name BattleController
extends Node3D
## The battle screen: arena, party panel, command menu, targeting and event animation.
## All rules live in BattleEngine; this node only presents them. Event playback is driven from
## _process (no coroutines) so freeing the scene mid-animation is always safe.

signal finished(result: Dictionary)

const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const BOOT_SCENE: String = "res://scenes/main/boot.tscn"
const BALANCE_PATH: String = "res://data/balance/battle.tres"
const GROUP: StringName = &"battle"
const EVENT_DELAY: float = 0.25 ## M05 playtest: 0.35 felt slow
const ENEMY_PAUSE: float = 0.4
## Third-person battle camera (M05 playtest): behind + above the acting hero, over the shoulder
## toward the enemies; pulls back behind the whole party on enemy turns.
const CAM_BEHIND_HERO: Vector3 = Vector3(-2.3, 3.2, -1.1) ## over the acting hero's LEFT shoulder (−Z is their left), close
const CAM_PARTY_VIEW: Vector3 = Vector3(-8.5, 5.4, 0.0) ## enemy turns: pulled further back + up behind the whole party
const CAM_MOVE_TIME: float = 0.45
const PARTY_X: float = -4.0
const ENEMY_X: float = 4.0
const COL_BAR_HP := Color(0.35, 0.78, 0.4)
const COL_BAR_GRIT := Color(0.9, 0.7, 0.25)

enum Phase { ANIMATING, MENU, SUBMENU, TARGET, END }

@export var party_paths: PackedStringArray = PartyVitals.DEFAULT_PARTY
@export var encounter: EncounterDef = preload("res://data/encounters/crawlers_two.tres")
@export var opening: StringName = &"normal"
## Fixed seed for replays/tests (any int, 0 included) when randomize_seed is false (M05 review #3).
@export var rng_seed: int = 0
## true: pick a fresh random seed per battle (recorded in seed_used() for replay).
@export var randomize_seed: bool = true
@export var items: Dictionary = {"date_cake": 3}
@export var auto_route: bool = true
## When non-empty, replaces party_paths (tests).
@export var party_override: Array[CharacterDef] = []
## Playback speed multiplier (tests use a high value).
@export var anim_speed: float = 1.0
## Dev/test scenes only (the boot menu's practice battle, scenes/battle/practice_battle.tscn): offer
## Retry on defeat. Real field battles never do — a loss goes to game over and the week-start
## rewind (Kayed 2026-12-03, design/gdd/combat.md R8); a field hand-off forces this off.
@export var allow_retry: bool = false

var _cam_tween: Tween

var _engine: BattleEngine
var _party_defs: Array[CharacterDef] = []
var _phase: Phase = Phase.ANIMATING
var _auto: bool = false
var _mode_token: int = 0 ## InputMode owner token (M05 review #7)
var _from_field: bool = false ## launched by SceneRouter.start_battle (M06)
var _battle_token: int = 0 ## pairs this battle with its return point (M06 review #2)
## Grit comes from / goes back to PartyVitals (true for field battles; tests may set it).
var carry_vitals: bool = false
var _seed_used: int = -1
var _action_counts: Dictionary = {} ## BattleUnit → actions performed (test hook)
var _finished_emitted: bool = false
var _result: Dictionary = {}
## Field battles (M09 review): the bag's battle items as they were when this attempt started, and
## what the accepted victory actually put in the bag / storeroom. Written once per attempt.
var _bag_start: Dictionary = {}
var _received: Dictionary = {}
var _committed: bool = false

var _arena: Node3D
var _nodes: Dictionary = {} ## BattleUnit → Node3D
var _tags: Dictionary = {} ## BattleUnit → Label3D (enemy bars)
var _markers: Dictionary = {} ## BattleUnit → Label3D
var _shown_hp: Dictionary = {} ## BattleUnit → int (HP as animated so far)

var _queue: Array[Dictionary] = []
var _timer: float = 0.0
var _ended_outcome: StringName = &""
var _auto_continue_timer: float = -1.0

var _menu_kind: StringName = &"main"
var _menu_index: int = 0
var _menu_actor: BattleUnit
var _pending_ability: AbilityDef
var _target_list: Array[BattleUnit] = []
var _target_index: int = 0
var _target_focus: BattleUnit ## highlighted in the party panel while choosing an ally

var _ui: CanvasLayer
var _party_rows: Dictionary = {} ## BattleUnit → {panel, hp, grit, hp_label, grit_label}
var _turn_label: Label
var _message: Label
var _menu_panel: PanelContainer
var _menu_box: VBoxContainer
var _victory_panel: PanelContainer
var _defeat_panel: PanelContainer
var _continue_buttons: Array[Button] = []
var _retry_button: Button
var _ui_built: bool = false


func _ready() -> void:
	_mode_token = InputMode.push(InputMode.BATTLE)
	var setup: Dictionary = SceneRouter.take_pending_battle()
	if not setup.is_empty():
		_from_field = true
		allow_retry = false # no Retry after a field loss
		_battle_token = int(setup.get("token", 0))
		carry_vitals = true
		encounter = setup["encounter"]
		opening = setup["opening"]
	_build_ui()
	_start_battle()


func _exit_tree() -> void:
	if _mode_token != 0:
		InputMode.release(_mode_token) # releases exactly our entry, even under a menu
		_mode_token = 0


# ---------------------------------------------------------------- public hooks

func engine() -> BattleEngine:
	return _engine


func is_animating() -> bool:
	return _phase == Phase.ANIMATING


## Seed this battle actually used (for replaying a bug report).
func seed_used() -> int:
	return _seed_used


## How many actions `unit` has performed this battle (test hook).
func action_count(unit: BattleUnit) -> int:
	return int(_action_counts.get(unit, 0))


func auto_play_party(on: bool) -> void:
	_auto = on
	if on and _phase == Phase.MENU:
		_auto_act()
	if on and _phase == Phase.END:
		_auto_continue_timer = 0.5


func victory_panel() -> Control:
	return _victory_panel


func defeat_panel() -> Control:
	return _defeat_panel


func continue_button() -> Button:
	return _continue_buttons[0] if _phase == Phase.END and _ended_outcome == &"victory" else _continue_buttons[1]


## The defeat panel's Retry, or null when this battle offers none (see allow_retry).
func retry_button() -> Button:
	return _retry_button


func _target_panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.32, 0.18, 0.95)
	sb.border_color = Color(0.5, 1.0, 0.6)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(4)
	return sb


## The name label of `u`'s party panel (tests).
func party_row_name(u: BattleUnit) -> String:
	return (_party_rows[u]["name"] as Label).text if _party_rows.has(u) else ""


func message_text() -> String:
	return _message.text


## Entries for the command menu level `kind`: &"main" | &"skill" | &"item".
## Each: {name: String, enabled: bool, ability: AbilityDef (null for submenu rows)}.
func menu_entries(kind: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var actor: BattleUnit = _engine.current_actor()
	if actor == null:
		return out
	var avail: Array[AbilityDef] = _engine.available_abilities(actor)
	match kind:
		&"main":
			var atk: AbilityDef = _first_of_kind(actor, &"attack")
			var grd: AbilityDef = _first_of_kind(actor, &"guard")
			out.append({"name": "Attack", "enabled": atk != null and avail.has(atk), "ability": atk})
			out.append({"name": "Skills", "enabled": _any_enabled(menu_entries(&"skill")), "ability": null, "submenu": &"skill"})
			out.append({"name": "Items", "enabled": _any_enabled(menu_entries(&"item")), "ability": null, "submenu": &"item"})
			out.append({"name": "Guard", "enabled": grd != null and avail.has(grd), "ability": grd})
		&"skill", &"item":
			for a in actor.def.abilities:
				if a.kind != kind:
					continue
				var label: String = a.display_name
				if kind == &"item":
					label += "  x%d" % _item_count(a)
				elif a.cost > 0:
					label += "  (%d Grit)" % a.cost
				out.append({"name": label, "enabled": avail.has(a), "ability": a})
	return out


## Rebuilds the open command menu from live state (call after changing a unit's stats).
func refresh_menu() -> void:
	_refresh_party_panel()
	if _phase == Phase.MENU or _phase == Phase.SUBMENU:
		_render_menu()


## Test/engine-free confirm of the highlighted entry is via input; this presses Continue.
func press_continue() -> void:
	_on_continue()


# ---------------------------------------------------------------- setup

func _start_battle() -> void:
	# Reset ALL flow state before building the new engine (M05 review #5): a retry must never
	# inherit Phase.END, timers or a half-made selection.
	_phase = Phase.ANIMATING
	_timer = 0.0
	_menu_kind = &"main"
	_menu_index = 0
	_menu_actor = null
	_pending_ability = null
	_target_list.clear()
	_target_focus = null
	_target_index = 0
	_action_counts.clear()
	if _arena:
		_arena.queue_free()
	_queue.clear()
	_nodes.clear()
	_tags.clear()
	_markers.clear()
	_shown_hp.clear()
	_finished_emitted = false
	_result = {}
	_ended_outcome = &""
	_auto_continue_timer = -1.0
	_party_defs.clear()
	if party_override.is_empty() and carry_vitals:
		_party_defs.append_array(Party.members()) # the party chosen in a safe room
	elif party_override.is_empty():
		for p in party_paths:
			var c: CharacterDef = load(p) as CharacterDef
			if c:
				_party_defs.append(c)
	else:
		_party_defs.append_array(party_override)
	var bal: BattleBalance = load(BALANCE_PATH) as BattleBalance
	if _party_defs.is_empty():
		push_warning("BattleController: no party members; using Humaid")
		_party_defs.append(load("res://data/characters/humaid.tres") as CharacterDef)
	_seed_used = randi() if randomize_seed else rng_seed
	# From the field, HP and Grit carry over between fights and only come back by resting (M06
	# playtest). A retry re-reads the same saved values, so it starts exactly like the first try.
	var start: Dictionary = PartyVitals.start_vitals(_party_defs) if carry_vitals else {}
	# From the field, battle items come out of the real bag (M09); the practice battle keeps its own.
	var use_items: Dictionary = items
	if carry_vitals:
		use_items = {}
		for e: Dictionary in Inventory.entries():
			if (e["def"] as ItemDef) and (e["def"] as ItemDef).category == &"consumable":
				use_items[e["id"]] = int(e["count"])
	# Snapshot what this attempt starts with: consumption is measured against it, never the live bag.
	_bag_start = use_items.duplicate() if carry_vitals else {}
	_received = {}
	_committed = false
	_engine = BattleEngine.new(_party_defs, encounter, opening, _seed_used, bal, use_items, start)
	_build_arena()
	_rebuild_party_rows()
	_victory_panel.hide()
	_defeat_panel.hide()
	_menu_panel.hide()
	_refresh_party_panel()
	match opening:
		&"advantage":
			_set_message("Advantage! You struck first.")
		&"ambush":
			_set_message("Ambush! They caught you off guard!")
	_start_next_turn()


func _build_arena() -> void:
	_arena = Node3D.new()
	_arena.name = "Arena"
	add_child(_arena)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 24)
	ground.mesh = plane
	_arena.add_child(ground)
	ToonMaterial.apply(ground, PALETTE, 7, false, GROUP)
	var party: Array[BattleUnit] = _engine.state.party()
	var foes: Array[BattleUnit] = _engine.state.enemies()
	for u in party:
		_spawn_unit(u, Vector3(PARTY_X, 0.0, (u.index - (party.size() - 1) * 0.5) * 3.4), true)
	for u in foes:
		_spawn_unit(u, Vector3(ENEMY_X, 0.0, (u.index - (foes.size() - 1) * 0.5) * 4.2), false)


func _spawn_unit(u: BattleUnit, pos: Vector3, is_party: bool) -> void:
	var root := Node3D.new()
	root.name = u.key()
	root.position = pos
	root.rotation.y = deg_to_rad(90.0 if is_party else -90.0)
	_arena.add_child(root)
	var top: float
	if is_party:
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.45
		cap.height = 1.7
		body.mesh = cap
		body.position.y = 0.85
		root.add_child(body)
		ToonMaterial.apply(body, PALETTE, u.def.palette_index, true, GROUP)
		var head := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.32
		sph.height = 0.64
		head.mesh = sph
		head.position.y = 2.0
		root.add_child(head)
		ToonMaterial.apply(head, PALETTE, 11, true, GROUP)
		top = 2.5
	else:
		var blob := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.95
		sph.height = 1.2
		sph.radial_segments = 10
		sph.rings = 5
		blob.mesh = sph
		blob.position.y = 0.6
		root.add_child(blob)
		ToonMaterial.apply(blob, PALETTE, u.def.palette_index, true, GROUP)
		for side: float in [-0.3, 0.3]:
			var eye := MeshInstance3D.new()
			var es := SphereMesh.new()
			es.radius = 0.12
			es.height = 0.24
			eye.mesh = es
			eye.position = Vector3(side, 0.85, 0.8)
			root.add_child(eye)
			ToonMaterial.apply(eye, PALETTE, 11, false, GROUP)
		top = 1.9
	_nodes[u] = root
	_shown_hp[u] = u.hp
	var marker := Label3D.new()
	marker.text = "▼"
	marker.font_size = 96
	marker.pixel_size = 0.01
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	marker.modulate = Color(1.0, 0.9, 0.3)
	marker.outline_size = 16
	marker.position = Vector3(0, top + (1.0 if not is_party else 0.7), 0)
	marker.visible = false
	root.add_child(marker)
	_markers[u] = marker
	if not is_party:
		var tag := Label3D.new()
		tag.font_size = 30
		tag.pixel_size = 0.01
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.outline_size = 12
		tag.position = Vector3(0, top + 0.1, 0)
		root.add_child(tag)
		_tags[u] = tag
		_update_tag(u)


func _update_tag(u: BattleUnit) -> void:
	var tag: Label3D = _tags.get(u)
	if tag == null:
		return
	var hp: int = _shown_hp[u]
	var frac: float = clampf(float(hp) / float(u.def.max_hp), 0.0, 1.0)
	var filled: int = ceili(frac * 10.0)
	tag.text = "%s\n%s%s %d" % [u.def.display_name, "█".repeat(filled), "░".repeat(10 - filled), hp]
	tag.modulate = Color(0.8, 0.95, 0.8) if frac > 0.3 else Color(1.0, 0.55, 0.45)


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	_ui = CanvasLayer.new()
	add_child(_ui)
	_turn_label = _make_label(24)
	_turn_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_turn_label.offset_top = 12.0
	_turn_label.offset_bottom = 44.0
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(_turn_label)
	_message = _make_label(28)
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 52.0
	_message.offset_bottom = 92.0
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
	_ui.add_child(_message)

	_menu_panel = PanelContainer.new()
	_menu_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_menu_panel.offset_left = 16.0
	_menu_panel.offset_bottom = -150.0
	_menu_panel.offset_top = -330.0
	_menu_panel.offset_right = 260.0
	_menu_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_menu_box = VBoxContainer.new()
	_menu_panel.add_child(_menu_box)
	_ui.add_child(_menu_panel)

	_victory_panel = _make_end_panel("Victory!", false)
	_defeat_panel = _make_end_panel("", true)


func _make_label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.12))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _make_end_panel(title: String, defeat: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -220.0
	panel.offset_right = 220.0
	panel.offset_top = -140.0
	panel.offset_bottom = 140.0
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var t := _make_label(40)
	t.name = "Title"
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var body := _make_label(22)
	body.name = "Body"
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(body)
	var cont := Button.new()
	cont.text = "Continue"
	cont.add_theme_font_size_override("font_size", 24)
	cont.pressed.connect(_on_continue)
	box.add_child(cont)
	_continue_buttons.append(cont)
	if defeat and allow_retry and not _from_field:
		var retry := Button.new()
		retry.text = "Retry"
		retry.add_theme_font_size_override("font_size", 24)
		retry.pressed.connect(_on_retry)
		box.add_child(retry)
		_retry_button = retry
	panel.hide()
	_ui.add_child(panel)
	return panel


func _rebuild_party_rows() -> void:
	for r: Dictionary in _party_rows.values():
		(r["panel"] as Control).queue_free()
	_party_rows.clear()
	var existing: Node = _ui.get_node_or_null("PartyBar")
	if existing:
		_ui.remove_child(existing)
		existing.queue_free()
	var bar := HBoxContainer.new()
	bar.name = "PartyBar"
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 16.0
	bar.offset_right = -16.0
	bar.offset_top = -136.0
	bar.offset_bottom = -12.0
	bar.add_theme_constant_override("separation", 12)
	_ui.add_child(bar)
	for u in _engine.state.party():
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(panel)
		var box := VBoxContainer.new()
		panel.add_child(box)
		var name_l := _make_label(24)
		name_l.text = u.def.display_name
		box.add_child(name_l)
		var hp := _make_bar(COL_BAR_HP)
		var grit := _make_bar(COL_BAR_GRIT)
		box.add_child(hp["bar"])
		box.add_child(grit["bar"])
		_party_rows[u] = {"panel": panel, "name": name_l, "hp": hp["bar"], "hp_label": hp["label"],
			"grit": grit["bar"], "grit_label": grit["label"]}


func _make_bar(color: Color) -> Dictionary:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 26)
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.1, 0.16, 0.9)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	var label := _make_label(18)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(label)
	return {"bar": bar, "label": label}


func _refresh_party_panel() -> void:
	var actor: BattleUnit = _engine.current_actor() if _engine else null
	for u: BattleUnit in _party_rows:
		var r: Dictionary = _party_rows[u]
		var hp: int = _shown_hp.get(u, u.hp)
		(r["hp"] as ProgressBar).max_value = u.def.max_hp
		(r["hp"] as ProgressBar).value = hp
		(r["hp_label"] as Label).text = "HP %d/%d" % [hp, u.def.max_hp]
		(r["grit"] as ProgressBar).max_value = maxi(1, u.def.max_grit)
		(r["grit"] as ProgressBar).value = u.grit
		(r["grit_label"] as Label).text = "Grit %d/%d" % [u.grit, u.def.max_grit]
		var panel := r["panel"] as PanelContainer
		var current: bool = u == actor and _phase != Phase.END
		var targeted_ally: bool = u == _target_focus
		if targeted_ally:
			panel.add_theme_stylebox_override("panel", _target_panel_style()) # green: receiving it
			panel.self_modulate = Color(1, 1, 1)
		else:
			panel.remove_theme_stylebox_override("panel")
			panel.self_modulate = Color(1.0, 0.9, 0.4) if current else (Color(1, 1, 1) if u.alive() else Color(0.5, 0.5, 0.5))
		var prefix: String = "» " if targeted_ally else ("▶ " if current else "")
		(r["name"] as Label).text = prefix + u.def.display_name


func _set_message(text: String) -> void:
	_message.text = text


# ---------------------------------------------------------------- turn flow

func _start_next_turn() -> void:
	_refresh_party_panel()
	if _engine.outcome() != &"ongoing":
		_enter_end(_engine.outcome())
		return
	var actor: BattleUnit = _engine.current_actor()
	_turn_label.text = "Round %d  -  %s" % [_engine.state.round, actor.def.display_name]
	_focus_camera(actor)
	if actor.side == &"enemy":
		_phase = Phase.ANIMATING
		_timer = ENEMY_PAUSE
		_queue = [{"type": &"_enemy_turn"}]
		return
	if not _engine.can_act(actor):
		# Nothing usable (M05 review #1): pass automatically instead of showing a dead menu.
		_phase = Phase.ANIMATING
		_queue.clear()
		_queue.append_array(_engine.pass_turn(actor))
		_timer = 0.0
		return
	if _auto:
		_phase = Phase.ANIMATING
		_timer = 0.1
		_queue = [{"type": &"_auto_turn"}]
		return
	_open_main_menu(actor)


## Glides the camera behind + above `actor` (party) or behind the whole party (enemy turn),
## always looking toward the enemy group.
func _focus_camera(actor: BattleUnit) -> void:
	var cam := get_node_or_null("Camera3D") as Camera3D
	if cam == null:
		return
	var look_at_point := Vector3(ENEMY_X, 0.9, 0.0)
	var from: Vector3
	if actor != null and actor.side == &"party" and _nodes.has(actor):
		from = (_nodes[actor] as Node3D).position + CAM_BEHIND_HERO
		# Aim between the enemies and the hero's shoulder so the hero stays in the foreground.
		look_at_point = look_at_point.lerp((_nodes[actor] as Node3D).position + Vector3(0, 1.2, 0), 0.45)
	else:
		from = Vector3(PARTY_X, 0.0, 0.0) + CAM_PARTY_VIEW
	var goal := Transform3D(Basis(), from).looking_at(look_at_point, Vector3.UP)
	if _cam_tween:
		_cam_tween.kill()
	_cam_tween = create_tween()
	_cam_tween.tween_property(cam, "global_transform", goal, CAM_MOVE_TIME / maxf(anim_speed, 0.1)) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _open_main_menu(actor: BattleUnit) -> void:
	_menu_actor = actor
	_menu_kind = &"main"
	_phase = Phase.MENU
	_menu_index = _first_enabled(menu_entries(&"main"))
	_render_menu()
	_menu_panel.show()


func _render_menu() -> void:
	for c in _menu_box.get_children():
		_menu_box.remove_child(c)
		c.queue_free()
	var entries: Array[Dictionary] = menu_entries(_menu_kind)
	var head := _make_label(20)
	head.text = _menu_actor.def.display_name if _menu_kind == &"main" else ("Skills" if _menu_kind == &"skill" else "Items")
	head.add_theme_color_override("font_color", Color(0.95, 0.82, 0.48))
	_menu_box.add_child(head)
	if entries.is_empty():
		var none := _make_label(22)
		none.text = "(nothing)"
		_menu_box.add_child(none)
	for i in entries.size():
		var e: Dictionary = entries[i]
		var l := _make_label(24)
		var suffix: String = " ▸" if e.has("submenu") else ""
		l.text = ("▶ " if i == _menu_index else "   ") + String(e["name"]) + suffix
		if not bool(e["enabled"]):
			l.add_theme_color_override("font_color", Color(0.5, 0.5, 0.55))
		elif i == _menu_index:
			l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
		_menu_box.add_child(l)


func _unhandled_input(event: InputEvent) -> void:
	if InputMode.current() != InputMode.BATTLE:
		return # an overlay (pause menu) owns input
	if _phase == Phase.MENU or _phase == Phase.SUBMENU:
		var entries: Array[Dictionary] = menu_entries(_menu_kind)
		if event.is_action_pressed("ui_down"):
			_menu_index = _step_enabled(entries, _menu_index, 1)
			_render_menu()
		elif event.is_action_pressed("ui_up"):
			_menu_index = _step_enabled(entries, _menu_index, -1)
			_render_menu()
		elif event.is_action_pressed("ui_accept"):
			_confirm_menu()
		elif event.is_action_pressed("ui_cancel") and _phase == Phase.SUBMENU:
			_menu_kind = &"main"
			_phase = Phase.MENU
			_menu_index = 0
			_render_menu()
		else:
			return
		get_viewport().set_input_as_handled()
	elif _phase == Phase.TARGET:
		if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
			_move_target(1)
		elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
			_move_target(-1)
		elif event.is_action_pressed("ui_accept"):
			_confirm_target()
		elif event.is_action_pressed("ui_cancel"):
			var was_ally: bool = _target_focus != null
			_end_targeting()
			if was_ally:
				_focus_camera(_menu_actor)
			_phase = Phase.SUBMENU if _menu_kind != &"main" else Phase.MENU
			_menu_panel.show()
			_render_menu()
		else:
			return
		get_viewport().set_input_as_handled()


func _confirm_menu() -> void:
	var entries: Array[Dictionary] = menu_entries(_menu_kind)
	if _menu_index < 0 or _menu_index >= entries.size():
		return
	if not bool(entries[_menu_index]["enabled"]):
		_set_message("Can't use that right now.") # explain instead of silently ignoring
		_render_menu()
		return
	var e: Dictionary = entries[_menu_index]
	if e.has("submenu"):
		_menu_kind = e["submenu"]
		_phase = Phase.SUBMENU
		_menu_index = _first_enabled(menu_entries(_menu_kind))
		_render_menu()
		return
	_choose_ability(e["ability"])


func _choose_ability(ability: AbilityDef) -> void:
	_pending_ability = ability
	var valid: Array[BattleUnit] = _engine.valid_targets(_menu_actor, ability)
	if ability.target in [&"all_enemies", &"all_allies"]:
		_execute(ability, valid)
		return
	if ability.target == &"self":
		_execute(ability, [_menu_actor] as Array[BattleUnit])
		return
	_target_list = valid
	_target_index = 0
	_phase = Phase.TARGET
	_menu_panel.hide()
	_show_target_marker()


func _move_target(dir: int) -> void:
	_target_index = posmod(_target_index + dir, _target_list.size())
	_show_target_marker()


## Shows who is targeted: 3D marker, a text line (name + HP) and, for allies, a highlighted
## party panel with the camera turned to face the party (M06 playtest: "no way to tell who I'm
## giving the date cake to").
func _show_target_marker() -> void:
	_clear_markers()
	var t: BattleUnit = _target_list[_target_index]
	(_markers[t] as Label3D).visible = true
	var on_ally: bool = t.side == &"party"
	_target_focus = t if on_ally else null
	_set_message("%s → %s  (HP %d/%d)      ←/→ choose · Enter confirm · Esc back"
		% [_pending_ability.display_name, t.def.display_name, t.hp, t.def.max_hp])
	_refresh_party_panel()
	if on_ally:
		_focus_camera_on_party()


## The unit currently under the target cursor (null when not choosing a target).
func targeted() -> BattleUnit:
	return _target_list[_target_index] if _phase == Phase.TARGET and not _target_list.is_empty() else null


func _end_targeting() -> void:
	_clear_markers()
	_target_focus = null
	_set_message("")
	_refresh_party_panel()


## Faces the party from the enemy side so ally targets are visible.
func _focus_camera_on_party() -> void:
	var cam := get_node_or_null("Camera3D") as Camera3D
	if cam == null:
		return
	var centre := Vector3(PARTY_X, 1.1, 0.0)
	var from := centre + Vector3(7.0, 2.2, 0.0)
	var goal := Transform3D(Basis(), from).looking_at(centre, Vector3.UP)
	if _cam_tween:
		_cam_tween.kill()
	_cam_tween = create_tween()
	_cam_tween.tween_property(cam, "global_transform", goal, CAM_MOVE_TIME / maxf(anim_speed, 0.1)) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _confirm_target() -> void:
	_end_targeting()
	_execute(_pending_ability, [_target_list[_target_index]] as Array[BattleUnit])


func _clear_markers() -> void:
	for m: Label3D in _markers.values():
		m.visible = false


func _execute(ability: AbilityDef, targets: Array[BattleUnit]) -> void:
	var is_all: bool = ability.target in [&"all_enemies", &"all_allies"]
	var events: Array[Dictionary] = _engine.act(_menu_actor, ability, targets)
	if events.is_empty():
		# The engine rejected it (M05 review #4): stay in the menu, rebuilt from current state.
		_clear_markers()
		_set_message("Can't do that right now.")
		_open_main_menu(_menu_actor)
		return
	_action_counts[_menu_actor] = action_count(_menu_actor) + 1
	_menu_panel.hide()
	_phase = Phase.ANIMATING
	_queue.clear()
	if is_all:
		_queue.append({"type": &"_mark_all", "targets": targets})
	_queue.append_array(events)
	_timer = 0.0


func _auto_act() -> void:
	var actor: BattleUnit = _engine.current_actor()
	if actor == null or actor.side != &"party":
		return
	_menu_actor = actor
	var avail: Array[AbilityDef] = _engine.available_abilities(actor)
	if avail.is_empty():
		return
	var ability: AbilityDef = avail[0]
	var valid: Array[BattleUnit] = _engine.valid_targets(actor, ability)
	var targets: Array[BattleUnit] = valid if ability.target in [&"all_enemies", &"all_allies"] else valid.slice(0, 1)
	_execute(ability, targets)


# ---------------------------------------------------------------- playback

func _process(delta: float) -> void:
	if _auto_continue_timer >= 0.0:
		_auto_continue_timer -= delta * anim_speed
		if _auto_continue_timer < 0.0:
			_on_continue()
		return
	if _phase != Phase.ANIMATING:
		return
	_timer -= delta * anim_speed
	if _timer > 0.0:
		return
	if _queue.is_empty():
		_start_next_turn()
		return
	var ev: Dictionary = _queue.pop_front()
	_timer = _play_event(ev)


## Plays one event; returns the delay before the next one.
func _play_event(ev: Dictionary) -> float:
	if ev["type"] != &"_mark_all":
		_clear_markers()
	match ev["type"]:
		&"_enemy_turn":
			var events: Array[Dictionary] = _engine.enemy_turn()
			_queue.append_array(events)
			return 0.0
		&"_auto_turn":
			_auto_act()
			return 0.0
		&"_mark_all":
			for t: BattleUnit in ev["targets"]:
				(_markers[t] as Label3D).visible = true
			return 0.5
		&"action":
			var actor: BattleUnit = ev["actor"]
			var ability: AbilityDef = ev["ability"]
			_set_message("%s uses %s!" % [actor.def.display_name, ability.display_name])
			_lunge(actor)
			_refresh_party_panel()
			return EVENT_DELAY
		&"damage":
			_on_damage(ev)
			return EVENT_DELAY
		&"heal":
			var t: BattleUnit = ev["target"]
			_shown_hp[t] = mini(t.def.max_hp, int(_shown_hp[t]) + int(ev["amount"]))
			_popup(t, "+%d" % int(ev["amount"]), Color(0.45, 1.0, 0.5), 1.0)
			_set_message("%s recovers %d HP." % [t.def.display_name, int(ev["amount"])])
			_after_hp_change(t)
			return EVENT_DELAY
		&"status":
			var t: BattleUnit = ev["target"]
			if ev["status"] == &"stun":
				_popup(t, "Stunned!", Color(1.0, 0.85, 0.3), 1.0)
				_set_message("%s is stunned!" % t.def.display_name)
			else:
				_popup(t, "Guard", Color(0.6, 0.8, 1.0), 1.0)
			return EVENT_DELAY
		&"ko":
			var t: BattleUnit = ev["target"]
			_set_message("%s is defeated!" % t.def.display_name)
			_drop(t)
			return EVENT_DELAY
		&"skip":
			var a: BattleUnit = ev["actor"]
			if ev.get("reason", &"") == &"stun":
				_popup(a, "Stunned!", Color(1.0, 0.85, 0.3), 1.0)
				_set_message("%s is stunned and loses the turn!" % a.def.display_name)
			else:
				_popup(a, "...", Color(0.8, 0.8, 0.85), 0.9)
				_set_message("%s has nothing to do and waits." % a.def.display_name)
			return EVENT_DELAY
		&"round":
			_turn_label.text = "Round %d" % int(ev["round"])
			return 0.0
		&"end":
			_ended_outcome = ev["outcome"]
			_queue.clear()
			_enter_end(_ended_outcome)
			return 0.0
	return 0.0


func _on_damage(ev: Dictionary) -> void:
	var t: BattleUnit = ev["target"]
	if bool(ev["missed"]):
		_popup(t, "Miss", Color(0.85, 0.85, 0.9), 1.0)
		_set_message("Missed!")
		return
	var amount: int = int(ev["amount"])
	_shown_hp[t] = maxi(0, int(_shown_hp[t]) - amount)
	var crit: bool = bool(ev["crit"])
	var col := Color(1.0, 0.9, 0.2) if crit else Color(1, 1, 1)
	_popup(t, ("%d!" % amount) if crit else str(amount), col, 1.5 if crit else 1.0)
	var rise: float = 1.0
	if bool(ev["weak"]):
		rise += 0.45
		_popup(t, "WEAK!", Color(1.0, 0.55, 0.2), 0.8, rise)
		_set_message("WEAK!")
	if bool(ev["resisted"]):
		rise += 0.45
		_popup(t, "Resist", Color(0.6, 0.7, 0.9), 0.7, rise)
		_set_message("Resisted.")
	if bool(ev["guarded"]):
		rise += 0.45
		_popup(t, "Guard", Color(0.6, 0.8, 1.0), 0.7, rise)
	if crit:
		_set_message("Critical hit!")
	_hit_flash(t)
	_after_hp_change(t)


func _after_hp_change(t: BattleUnit) -> void:
	_update_tag(t)
	_refresh_party_panel()


func _popup(u: BattleUnit, text: String, color: Color, scale_f: float, rise: float = 1.0) -> void:
	var node: Node3D = _nodes[u]
	var l := Label3D.new()
	l.text = text
	l.font_size = int(64 * scale_f)
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = color
	l.outline_size = 14
	l.outline_modulate = Color(0.05, 0.05, 0.12)
	_arena.add_child(l)
	l.global_position = node.global_position + Vector3(0, 2.4 + (rise - 1.0), 0.4)
	var tw: Tween = l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 1.1, 0.9 / maxf(anim_speed, 0.1))
	tw.tween_property(l, "modulate:a", 0.0, 0.9 / maxf(anim_speed, 0.1)).set_delay(0.4 / maxf(anim_speed, 0.1))
	tw.chain().tween_callback(l.queue_free)


func _lunge(u: BattleUnit) -> void:
	var node: Node3D = _nodes[u]
	var dir: float = 1.0 if u.side == &"party" else -1.0
	var base_x: float = PARTY_X if u.side == &"party" else ENEMY_X
	var s: float = maxf(anim_speed, 0.1)
	var tw: Tween = node.create_tween()
	tw.tween_property(node, "position:x", base_x + dir * 0.9, 0.12 / s)
	tw.tween_property(node, "position:x", base_x, 0.2 / s)


func _hit_flash(u: BattleUnit) -> void:
	var node: Node3D = _nodes[u]
	var s: float = maxf(anim_speed, 0.1)
	var base_z: float = node.position.z
	var tw: Tween = node.create_tween()
	tw.tween_property(node, "position:z", base_z + 0.15, 0.05 / s)
	tw.tween_property(node, "position:z", base_z - 0.15, 0.05 / s)
	tw.tween_property(node, "position:z", base_z, 0.05 / s)


func _drop(u: BattleUnit) -> void:
	var node: Node3D = _nodes[u]
	var s: float = maxf(anim_speed, 0.1)
	var tw: Tween = node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "scale", Vector3(1.0, 0.1, 1.0), 0.4 / s)
	tw.tween_property(node, "position:y", -0.2, 0.4 / s)
	if u.side == &"enemy":
		tw.chain().tween_callback(node.hide)
	var tag: Label3D = _tags.get(u)
	if tag:
		tag.hide()
	_refresh_party_panel()


# ---------------------------------------------------------------- end

func _enter_end(outcome: StringName) -> void:
	if _phase == Phase.END:
		return
	_phase = Phase.END
	_ended_outcome = outcome
	_menu_panel.hide()
	_clear_markers()
	_result = _engine.result()
	_refresh_party_panel()
	if outcome == &"victory":
		_commit_victory()
		var body := _victory_panel.get_child(0).get_node("Body") as Label
		var lines: PackedStringArray = ["XP: %d" % int(_result["xp"])]
		# Field battles show what actually arrived (the bag may be full); practice shows the drop.
		var loot: Dictionary = _received.get("bag", {}) if carry_vitals else _result["loot"]
		for k: Variant in loot:
			lines.append("%s x%d" % [Inventory.display_name(String(k)).capitalize(), int(loot[k])])
		var stored: Dictionary = _received.get("stored", {})
		if not stored.is_empty():
			lines.append("Bag full: %s sent to the storeroom" % BuildRules.cost_text(stored))
		if loot.is_empty() and stored.is_empty():
			lines.append("No loot")
		body.text = "\n".join(lines)
		_victory_panel.show()
		_continue_buttons[0].grab_focus()
	else:
		var title: String = "%s falls..." % _party_defs[0].display_name if not _party_defs.is_empty() else "The party falls..."
		(_defeat_panel.get_child(0).get_node("Title") as Label).text = title
		(_defeat_panel.get_child(0).get_node("Body") as Label).text = "The echoes close in."
		_defeat_panel.show()
		_continue_buttons[1].grab_focus()
	if _auto:
		_auto_continue_timer = 0.5


func _on_continue() -> void:
	if _finished_emitted or _phase != Phase.END:
		return
	_finished_emitted = true
	_auto_continue_timer = -1.0
	EventBus.battle_finished.emit(_result)
	finished.emit(_result)
	if _from_field:
		if _result.get("outcome") != &"victory":
			Calendar.set_game_over_reason(&"defeat")
		SceneRouter.finish_battle(_result, _battle_token) # back to the field (victory) or game over (defeat)
	elif auto_route:
		SceneRouter.go_to(BOOT_SCENE)


## Field victory (M09 review): written back exactly once, when the victory is accepted. Items used
## = the attempt's starting count − what's left (never measured against the live bag); loot goes in
## the bag, any overflow to the storeroom. A defeat or a retry writes nothing: that attempt's HP,
## Grit and items are all rolled back together (a retry starts from the same saved state).
func _commit_victory() -> void:
	if _committed or not carry_vitals:
		return
	_committed = true
	PartyVitals.store_after_battle(_engine.state.party())
	for id: Variant in _bag_start:
		var used: int = int(_bag_start[id]) - int(_engine.state.items.get(id, 0))
		if used > 0:
			Inventory.remove(String(id), mini(used, Inventory.count(String(id))))
	_received = Inventory.give(_result.get("loot", {}))
	Progress.add_xp(int(_result.get("xp", 0)))


func received() -> Dictionary:
	return _received


func _on_retry() -> void:
	if _phase != Phase.END or not allow_retry or _from_field:
		return
	if not randomize_seed:
		rng_seed += 1 # a different but reproducible retry
	_auto_continue_timer = -1.0
	_ended_outcome = &""
	_start_battle()


# ---------------------------------------------------------------- helpers

func _first_of_kind(actor: BattleUnit, kind: StringName) -> AbilityDef:
	for a in actor.def.abilities:
		if a.kind == kind:
			return a
	return null


func _item_count(a: AbilityDef) -> int:
	var items_d: Dictionary = _engine.state.items
	return int(items_d.get(String(a.item_id), items_d.get(a.item_id, 0)))


func _any_enabled(entries: Array[Dictionary]) -> bool:
	for e in entries:
		if bool(e["enabled"]):
			return true
	return false


func _first_enabled(entries: Array[Dictionary]) -> int:
	for i in entries.size():
		if bool(entries[i]["enabled"]):
			return i
	return 0


func _step_enabled(entries: Array[Dictionary], from: int, dir: int) -> int:
	var n: int = entries.size()
	if n == 0:
		return 0
	var i: int = from
	for k in n:
		i = posmod(i + dir, n)
		if bool(entries[i]["enabled"]):
			return i
	return from
