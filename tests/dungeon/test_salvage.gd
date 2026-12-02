extends GutTest
## M09: salvage piles (weekly), pickup feedback, a full bag.

const SECTION := preload("res://scenes/dungeon/layer_1/section_a.tscn")
const PATH := "res://scenes/dungeon/layer_1/section_a.tscn"


func before_each() -> void:
	GameState.reset()
	SceneRouter.navigate = false
	SceneRouter.clear_handoff()
	Calendar.clear_failure()
	Calendar.route_game_over = false


func after_each() -> void:
	SceneRouter.navigate = true
	SceneRouter.clear_handoff()
	Calendar.route_game_over = true
	GameState.reset()


func _section() -> Node:
	var s: Node = SECTION.instantiate()
	s.set(&"auto_route", false)
	add_child_autofree(s)
	for e: FieldEnemy in s.enemies():
		e.set_target(null)
	return s


func test_layer1_has_salvage_of_every_material() -> void:
	var s := _section()
	var kinds: Dictionary = {}
	for row: Array in preload("res://scripts/dungeon/layer1_section_a_layout.gd").SALVAGE:
		assert_not_null(s.salvage(row[0]), row[0])
		kinds[row[1]] = true
	assert_eq(kinds.keys().size(), 4, "timber, rope, nails, coral")


func test_taking_salvage_adds_to_the_bag_and_pops_feedback() -> void:
	var s := _section()
	var pile: SalvageNode = s.salvage("l1a_s_timber_plaza")
	assert_eq(pile.take(), 3)
	assert_eq(Inventory.count("old_timber"), 3)
	var pops: int = 0
	for c in s.get_node("World").get_children():
		if c is FloatingText:
			pops += 1
			assert_eq((c as FloatingText).text, "+3 old timber")
	assert_eq(pops, 1, "a '+3 old timber' floats up")
	assert_string_contains(s.materials_text(), "3 old timber")
	assert_eq(pile.take(), 0, "empty now")


func test_salvage_comes_back_next_week_not_before() -> void:
	var s := _section()
	s.salvage("l1a_s_rope_alley").take()
	s.queue_free()
	await wait_frames(2)
	Calendar.skip_days(1) # day 2, same week
	assert_false(WorldState.salvage_available(PATH, &"l1a_s_rope_alley", Calendar.day()))
	var again := _section()
	assert_null(again.salvage("l1a_s_rope_alley").get_node_or_null("Take"), "still empty this week")
	again.queue_free()
	await wait_frames(2)
	Calendar.skip_days(6) # day 8: a new week
	assert_true(WorldState.salvage_available(PATH, &"l1a_s_rope_alley", Calendar.day()))
	var later := _section()
	assert_not_null(later.salvage("l1a_s_rope_alley").get_node_or_null("Take"), "refilled")


func test_a_full_bag_takes_what_fits() -> void:
	var s := _section()
	Inventory.add("old_timber", 98)
	assert_eq(s.salvage("l1a_s_timber_plaza").take(), 1, "only room for one")
	assert_eq(Inventory.count("old_timber"), 99)
	assert_eq(s.salvage("l1a_s_timber_alley").take(), 0, "bag full: the pile stays")
	assert_true(s.salvage("l1a_s_timber_alley").is_available())


func test_a_pile_refills_in_the_open_section_when_the_week_turns() -> void:
	var s := _section()
	var pile: SalvageNode = s.salvage("l1a_s_rope_alley")
	pile.take()
	await wait_frames(1)
	assert_null(pile.get_node_or_null("Take"))
	Calendar.skip_days(5) # day 6: same week
	assert_null(pile.get_node_or_null("Take"), "not before the week turns")
	Calendar.skip_days(2) # day 8
	assert_not_null(pile.get_node_or_null("Take"), "back without leaving the section")
	assert_eq(pile.take(), 2, "and it can be taken")


func test_a_loaded_save_puts_piles_back_as_saved() -> void:
	var s := _section()
	var pile: SalvageNode = s.salvage("l1a_s_rope_alley")
	assert_eq(SaveService.save(7), OK)
	pile.take()
	await wait_frames(1)
	assert_null(pile.get_node_or_null("Take"))
	assert_eq(SaveService.load(7), OK) # rewind to before the pickup
	assert_not_null(pile.get_node_or_null("Take"), "the pile is back")
	pile.refresh()
	pile.refresh()
	assert_eq(pile.get_children().filter(func(c: Node) -> bool: return c is Interactable).size(), 1, "idempotent")
	assert_eq(pile.take(), 2)
	SaveService.delete(7)


func test_chest_overflow_goes_to_the_storeroom() -> void:
	var s := _section()
	var chest: Dictionary = s.CHESTS["l1a_loft_chest"]
	for id: String in chest:
		Inventory.add(id, Items.stack_max(id))
	s.open_chest("l1a_loft_chest", null, null)
	for id: String in chest:
		assert_eq(Storage.count(id), int(chest[id]), "nothing from the chest is lost")
	assert_string_contains(s.message_text(), "storeroom")
