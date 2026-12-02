class_name BuildMode
extends Node
## Free building in a dungeon section (M08 playtest: "build and place things any valid place").
## [B] / (Y) opens the build menu (ladder, rope bridge, safe room) with costs; pick one and a
## ghost snaps to the nearest valid spot ahead of Humaid (DungeonLayout.choose_spot) as he moves.
## The action button builds it there (pays the whole cost or nothing, permanent: the placement id
## goes into WorldState.built); [B] or Esc cancels. One safe room per section.

signal placed(id: String)
signal message(text: String)

## Structures, then rooms (built through a wall door; one of each per area; rooms other than the
## safe room need their blueprint, found by sketching the hand-made rooms — M08 playtest 2).
const KINDS: Array[String] = ["ladder", "bridge", "door", "pit", "shelter", "maqha", "store"]
const MYSTERY: String = "?????"
const DEFS: Dictionary = {
	"ladder": "res://data/buildables/ladder.tres",
	"bridge": "res://data/buildables/rope_bridge.tres",
	"door": "res://data/buildables/safe_room.tres",
	"pit": "res://data/buildables/pit_room.tres",
	"shelter": "res://data/buildables/shelter_room.tres",
	"maqha": "res://data/buildables/maqha_room.tres",
	"store": "res://data/buildables/store_room.tres",
}
const HINT_NONE: Dictionary = {
	"ladder": "Face the edge of a drop (or the foot of a wall) to place a ladder.",
	"bridge": "Face a gap (up to 6 m) with level ground on the far side.",
	"room": "Face a solid wall to build the door.",
}

var field: DungeonField
var layout: DungeonLayout
var _kind: String = ""
var _spot: Dictionary = {}
var _ghost: Node3D
var _menu: PanelContainer
var _menu_buttons: Dictionary = {} ## kind → Button
var _hint: Label
var _pause_token: int = 0
var _mode_token: int = 0


func _ready() -> void:
	# The menu pauses the tree, so this node must keep handling Esc / [B] while paused (M08 review #2).
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func is_placing() -> bool:
	return _kind != ""


func is_menu_open() -> bool:
	return _menu.visible


func current_spot() -> Dictionary:
	return _spot


func def_for(kind: String) -> BuildableDef:
	return load(DEFS[kind]) as BuildableDef


func has_room(kind: String) -> bool:
	return layout.has_room(kind)


func has_safe_room() -> bool:
	return has_room("door")


## "" if `kind` can be chosen now, else why not.
func why_not(kind: String) -> String:
	if DungeonLayout.is_room_kind(kind):
		if not Blueprints.known(kind):
			return "a blueprint not yet found"
		if has_room(kind):
			return "already built in this area"
	return ""


func open_menu() -> void:
	if is_menu_open() or is_placing():
		return
	for kind: String in KINDS:
		var b: Button = _menu_buttons[kind]
		var d: BuildableDef = def_for(kind)
		var why: String = why_not(kind)
		b.disabled = why != ""
		# An undiscovered room stays a mystery: no name, no cost (M09 playtest: spoilers).
		var shown_name: String = d.display_name if not DungeonLayout.is_room_kind(kind) or Blueprints.known(kind) \
			else MYSTERY
		b.text = "%s — %s" % [shown_name, why if why != "" else BuildRules.cost_text(d.cost)]
	_menu.visible = true
	_pause_token = PauseLock.acquire(get_tree())
	_mode_token = InputMode.push(InputMode.MENU)
	(_menu_buttons["ladder"] as Button).grab_focus()


func close_menu() -> void:
	_menu.visible = false
	_release()


## Starts placing `kind` (also the test hook). Refused when the kind isn't available.
func begin(kind: String) -> bool:
	close_menu()
	var why: String = why_not(kind)
	if why != "" or field.is_busy():
		message.emit("Can't build that: %s." % (why if why != "" else "not right now"))
		return false
	_kind = kind
	_spot = {}
	field.humaid().action_override = confirm
	_update(true)
	return true


func cancel() -> void:
	if not is_placing():
		return
	_kind = ""
	_spot = {}
	_clear_ghost()
	_hint.visible = false
	var h: HumaidController = field.humaid() if field else null
	if h and is_instance_valid(h) and h.action_override == confirm:
		h.action_override = Callable()


## Builds at the spot Humaid is facing NOW. Everything is rechecked here (blueprint, one room per
## kind, occupancy, his pose, hand-offs), the structure is prepared BEFORE payment, and only a
## successful payment is recorded (M08 review #7). True if built.
func confirm() -> bool:
	if not is_placing():
		return false
	if field.is_busy():
		return false
	var why: String = why_not(_kind)
	if why != "":
		message.emit("Can't build that: %s." % why)
		cancel()
		return false
	var h: HumaidController = field.humaid()
	var spot: Dictionary = layout.choose_spot(_kind, h.global_position, h.facing())
	if spot.is_empty() or not layout.can_place(spot["id"]):
		message.emit(_hint_none())
		return false
	var id: String = layout.canonical_placement(spot["id"])
	var probe: Node3D = DungeonStructures.make(layout, id)
	if probe == null:
		return false
	probe.free()
	var d: BuildableDef = def_for(_kind)
	if not BuildRules.pay(d.cost):
		message.emit("You need %s more." % BuildRules.cost_text(BuildRules.missing(d.cost)))
		return false
	var accepted: Array[String] = layout.apply_placements([id])
	if accepted.is_empty(): # can't happen after can_place; never keep the materials if it does
		for item: Variant in d.cost:
			Inventory.add(String(item), int(d.cost[item]))
		return false
	WorldState.mark_built(field.scene_file_path, StringName(id))
	message.emit(d.done_text)
	cancel()
	placed.emit(id)
	return true


func _physics_process(_delta: float) -> void:
	if is_placing() and not get_tree().paused:
		_update(false)


func _update(force: bool) -> void:
	var h: HumaidController = field.humaid()
	var spot: Dictionary = layout.choose_spot(_kind, h.global_position, h.facing())
	if not force and spot.get("id", "") == _spot.get("id", ""):
		return
	_spot = spot
	_clear_ghost()
	var d: BuildableDef = def_for(_kind)
	if spot.is_empty():
		_hint.text = "%s  ·  [B] cancel" % _hint_none()
	else:
		var part: Node3D = DungeonStructures.make(layout, spot["id"])
		_ghost = Buildable.ghost_of(part)
		part.free()
		field.add_child(_ghost)
		_hint.text = "%s build %s (%s)  ·  [B] cancel" % [InputHints.hint(&"interact"), d.object_text,
			BuildRules.cost_text(d.cost)]
	_hint.visible = true


func _hint_none() -> String:
	return HINT_NONE["room"] if DungeonLayout.is_room_kind(_kind) else HINT_NONE[_kind]


func _clear_ghost() -> void:
	if _ghost and is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null


func _unhandled_input(event: InputEvent) -> void:
	if is_menu_open():
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("build") or event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			close_menu()
		return
	if is_placing() and (event.is_action_pressed("build") or event.is_action_pressed("ui_cancel")
			or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		cancel()
		return
	if event.is_action_pressed("build") and InputMode.is_explore() and field.humaid().input_enabled \
			and not get_tree().paused and not field.is_busy():
		get_viewport().set_input_as_handled()
		open_menu()


func _exit_tree() -> void:
	cancel() # never leave the action override or a ghost behind
	_release()


func _release() -> void:
	if _mode_token != 0:
		InputMode.release(_mode_token)
		_mode_token = 0
	if _pause_token != 0:
		PauseLock.release(get_tree(), _pause_token)
		_pause_token = 0


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 51
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_menu = PanelContainer.new()
	_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.custom_minimum_size = Vector2(560, 0)
	_menu.position = Vector2(-280, -260)
	_menu.visible = false
	layer.add_child(_menu)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_menu.add_child(box)
	var title := Label.new()
	title.text = "Build"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	for kind: String in KINDS:
		if kind == "door":
			var rooms := Label.new()
			rooms.text = "Rooms (through a door in a wall)"
			rooms.add_theme_font_size_override("font_size", 18)
			box.add_child(rooms)
		var b := Button.new()
		b.custom_minimum_size = Vector2(520, 42)
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(begin.bind(kind))
		box.add_child(b)
		_menu_buttons[kind] = b
	var cancel_b := Button.new()
	cancel_b.text = "Cancel"
	cancel_b.custom_minimum_size = Vector2(480, 46)
	cancel_b.add_theme_font_size_override("font_size", 20)
	cancel_b.pressed.connect(close_menu)
	box.add_child(cancel_b)
	_hint = Label.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.offset_top = -170.0
	_hint.offset_bottom = -135.0
	_hint.offset_left = -600.0
	_hint.offset_right = 600.0
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 22)
	_hint.add_theme_color_override("font_color", Color(0.6, 0.95, 1.0))
	_hint.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06))
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.visible = false
	layer.add_child(_hint)


## For tests.
func menu_button(kind: String) -> Button:
	return _menu_buttons[kind]


func hint_text() -> String:
	return _hint.text
