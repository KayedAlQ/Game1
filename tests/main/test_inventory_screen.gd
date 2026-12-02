extends GutTest
## M09: the bag screen opens with [I], lists the inventory, closes with Esc, and stays shut
## while another menu holds the game.


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	PauseLock.reset(get_tree())
	InputMode.reset()
	GameState.reset()


func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait_process_frames(3)


func test_i_opens_the_bag_and_esc_closes_it() -> void:
	Inventory.add("old_timber", 4)
	var bag := InventoryScreen.new()
	add_child_autofree(bag)
	await _press(&"inventory")
	assert_true(bag.is_open())
	assert_true(get_tree().paused)
	var texts: Array[String] = bag.slot_texts()
	assert_eq(texts.size(), 2)
	assert_string_contains(texts[0], "Old Timber  ×4")
	assert_string_contains(texts[1], "Date Cake  ×3")
	assert_string_contains(bag.description_text(), "Beams and planks", "first slot focused, described")
	await _press(&"ui_cancel")
	assert_false(bag.is_open())
	assert_false(get_tree().paused)


func test_the_bag_doesnt_open_over_another_menu() -> void:
	var bag := InventoryScreen.new()
	add_child_autofree(bag)
	var token: int = InputMode.push(InputMode.MENU)
	await _press(&"inventory")
	assert_false(bag.is_open())
	InputMode.release(token)
