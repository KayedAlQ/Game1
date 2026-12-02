extends GutTest
## M08 playtest: party swap — Humaid + 2 companions, stored in GameState.party.


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	get_tree().paused = false
	GameState.reset()


func test_default_party_when_empty() -> void:
	assert_eq(Party.ids(), ["humaid", "mahra", "kayed"])
	assert_eq(Party.members().size(), 3)


func test_swap_in_george() -> void:
	assert_true(Party.set_companions("kayed", "george"))
	assert_eq(Party.ids(), ["humaid", "kayed", "george"])
	assert_eq(PartyVitals.party()[2].id, &"george")


func test_invalid_choices_are_refused() -> void:
	assert_false(Party.set_companions("kayed", "kayed"), "twice")
	assert_false(Party.set_companions("humaid", "kayed"), "the leader isn't a companion")
	assert_false(Party.set_companions("barghash", "kayed"), "not on the roster")
	assert_eq(Party.ids(), Party.DEFAULT)


func test_schema_rejects_bad_parties() -> void:
	var s: Dictionary = StateSchema.defaults()
	s["party"] = ["mahra", "kayed", "george"]
	assert_ne(StateSchema.validate(s), "", "Humaid must lead")
	s["party"] = ["humaid", "kayed"]
	assert_ne(StateSchema.validate(s), "")
	s["party"] = ["humaid", "kayed", "george"]
	assert_eq(StateSchema.validate(s), "")


func test_party_menu_applies_two_companions() -> void:
	var m := PartyMenu.new()
	add_child_autofree(m)
	m.open()
	assert_true(get_tree().paused)
	m.toggle("mahra").button_pressed = false
	m.toggle("george").button_pressed = true
	m.done_button().pressed.emit()
	assert_eq(Party.ids(), ["humaid", "kayed", "george"])
	assert_false(m.is_open())
	assert_false(get_tree().paused)


func test_party_menu_needs_exactly_two() -> void:
	var m := PartyMenu.new()
	add_child_autofree(m)
	m.open()
	m.toggle("george").button_pressed = true # three ticked
	m.done_button().pressed.emit()
	assert_true(m.is_open(), "stays open")
	assert_string_contains(m.status_text(), "exactly 2")
	assert_eq(Party.ids(), Party.DEFAULT)
	m.close()


func test_field_battle_uses_the_chosen_party() -> void:
	Party.set_companions("mahra", "george")
	var b: BattleController = load("res://scenes/battle/battle.tscn").instantiate()
	b.auto_route = false
	b.randomize_seed = false
	b.carry_vitals = true
	add_child_autofree(b)
	var ids: Array = []
	for u in b.engine().state.party():
		ids.append(String(u.def.id))
	assert_eq(ids, ["humaid", "mahra", "george"])
