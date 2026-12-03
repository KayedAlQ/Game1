class_name MajlisTalk
extends CanvasLayer
## The majlis on screen (M13, design/gdd/majlis-bonds.md R4, R5.7): a guest list while Humaid is in the
## room (each name with their bond word + number + points to the next tier, and whether there is a new
## talk), and the conversation card: lines one by one → 2–3 answers → the reply → the bond after it
## ("the warm reply line still plays first; the number update shows after it"). Conversation v0 is
## temporary; the Dialogue Manager replaces it in M23.
##
## The card only shows. The scene applies the result (MajlisRules + the calendar) on `finished`, then
## calls show_result(). Backing out before an answer (Esc) emits `cancelled` and changes nothing.

signal finished(person: String, talk_id: String, choice: int) ## talk_id "" = a quiet evening
signal cancelled
signal closed

const PAPER := Color(0.97, 0.93, 0.84)
const INK := Color(0.2, 0.15, 0.12)
const FADED := Color(0.45, 0.38, 0.32)
const WARM := Color(0.55, 0.3, 0.12)

var person: String = ""
var talk: Dictionary = {}
var _queue: Array = [] ## lines still to show: [speaker, text]
var _phase: StringName = &"" ## &"lines" | &"choices" | &"reply" | &"result"
var _choice: int = -1
var _pause_token: int = 0
var _mode_token: int = 0
var _card: PanelContainer
var _speaker: Label
var _text: Label
var _buttons: VBoxContainer
var _guests: PanelContainer
var _guest_text: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 51
	_build()
	_card.visible = false
	_guests.visible = false


func is_open() -> bool:
	return _card.visible


## The guest list in the corner while Humaid is inside (`lines`: one per person); [] hides it.
func set_guest_list(title: String, lines: PackedStringArray) -> void:
	_guests.visible = not lines.is_empty()
	_guest_text.text = title + "\n" + "\n".join(lines)


func guest_list_text() -> String:
	return _guest_text.text if _guests.visible else ""


## A sitting: `t` from MajlisRules.next_talk.
func open_talk(who: String, t: Dictionary) -> void:
	person = who
	talk = t
	_choice = -1
	_queue = (t["lines"] as Array).duplicate()
	_open()
	_phase = &"lines"
	_next()


## A quiet evening: lines, no answers.
func open_quiet(who: String, lines: Array) -> void:
	person = who
	talk = {}
	_choice = -1
	_queue = lines.duplicate()
	_open()
	_phase = &"reply"
	_next()


## After the scene applied the evening: the bond now (and what changed).
func show_result(text: String) -> void:
	_phase = &"result"
	_speaker.text = BondRules.name_of(person)
	_text.text = text
	_set_buttons([["Continue", close]])


func close() -> void:
	if not is_open():
		return
	_card.visible = false
	_phase = &""
	_release()
	closed.emit()


## What the card says now (tests).
func texts() -> PackedStringArray:
	var out: PackedStringArray = [_speaker.text, _text.text]
	for b: Node in _buttons.get_children():
		if b is Button:
			out.append((b as Button).text)
	return out


## Presses the first button whose text contains `part` (tests). False if none.
func press(part: String) -> bool:
	for b: Node in _buttons.get_children():
		if b is Button and not (b as Button).disabled and (b as Button).text.contains(part):
			(b as Button).pressed.emit()
			return true
	return false


func phase() -> StringName:
	return _phase


func _open() -> void:
	if not _card.visible:
		_card.visible = true
		_pause_token = PauseLock.acquire(get_tree())
		_mode_token = InputMode.push(InputMode.MENU)


func _next() -> void:
	if not _queue.is_empty():
		var line: Array = _queue.pop_front()
		_speaker.text = String(line[0]) if String(line[0]) != "" else ""
		_text.text = String(line[1])
		_text.add_theme_color_override("font_color", INK if String(line[0]) != "" else FADED)
		_set_buttons([["Continue", _next]])
		return
	match _phase:
		&"lines":
			_phase = &"choices"
			_speaker.text = "Humaid"
			_text.text = "…"
			_text.add_theme_color_override("font_color", FADED)
			var items: Array = []
			var i: int = 0
			for c: Dictionary in talk["choices"]:
				var n: int = i
				items.append([String(c["text"]), func() -> void: _pick(n)])
				i += 1
			_set_buttons(items)
		&"reply":
			_phase = &"applying"
			finished.emit(person, String(talk.get("id", "")), _choice)


func _pick(n: int) -> void:
	_choice = n
	_phase = &"reply"
	_queue = (talk["choices"][n]["reply"] as Array).duplicate()
	_next()


func _set_buttons(items: Array) -> void:
	for b: Node in _buttons.get_children():
		b.name = String(b.name) + "_old"
		b.queue_free()
	var first: Button = null
	for it: Array in items:
		var b := Button.new()
		b.text = String(it[0])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(900, 44)
		b.add_theme_font_size_override("font_size", 22)
		var cb: Callable = it[1]
		b.pressed.connect(func() -> void: cb.call())
		_buttons.add_child(b)
		if first == null:
			first = b
	if first:
		first.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open() or not (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		return
	get_viewport().set_input_as_handled()
	if _phase == &"lines" or _phase == &"choices":
		_card.visible = false # backing out before an answer: nothing happens (R4.8)
		_phase = &""
		_release()
		cancelled.emit()
		closed.emit()
	elif _phase == &"result":
		close()


func _exit_tree() -> void:
	_release()


func _release() -> void:
	if _mode_token != 0:
		InputMode.release(_mode_token)
		_mode_token = 0
	if _pause_token != 0:
		PauseLock.release(get_tree(), _pause_token)
		_pause_token = 0


func _paper() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PAPER
	s.border_color = Color(0.62, 0.45, 0.25)
	s.set_border_width_all(3)
	s.set_corner_radius_all(10)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 10
	s.set_content_margin_all(22)
	return s


func _build() -> void:
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", _paper())
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.anchor_top = 1.0
	_card.anchor_bottom = 1.0
	_card.offset_left = -500
	_card.offset_right = 500
	_card.offset_top = -420
	_card.offset_bottom = -40
	add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_card.add_child(col)
	_speaker = Label.new()
	_speaker.add_theme_font_size_override("font_size", 26)
	_speaker.add_theme_color_override("font_color", WARM)
	col.add_child(_speaker)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(940, 0)
	_text.add_theme_font_size_override("font_size", 26)
	_text.add_theme_color_override("font_color", INK)
	col.add_child(_text)
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 6)
	_buttons.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_buttons.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(_buttons)
	var hint := Label.new()
	hint.text = "Esc: back out before you answer"
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", FADED)
	col.add_child(hint)
	_guests = PanelContainer.new()
	var gs := _paper()
	gs.bg_color = Color(PAPER, 0.92)
	gs.set_content_margin_all(14)
	_guests.add_theme_stylebox_override("panel", gs)
	_guests.position = Vector2(24, 150)
	_guests.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_guests)
	_guest_text = Label.new()
	_guest_text.add_theme_font_size_override("font_size", 18)
	_guest_text.add_theme_color_override("font_color", INK)
	_guests.add_child(_guest_text)
