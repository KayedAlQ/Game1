extends GutTest
## Humaid's hammer strike: a short forward dash with a live hit check (M06 playtest).

const HUMAID := preload("res://scenes/player/humaid.tscn")
const ENEMY := preload("res://scenes/dungeon/field_enemy.tscn")


func before_each() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(100, 0.4, 100)
	cs.shape = bs
	floor_body.add_child(cs)
	floor_body.position = Vector3(0, -0.2, 0)
	add_child_autofree(floor_body)


func _humaid() -> HumaidController:
	var h := HUMAID.instantiate() as HumaidController
	h.position = Vector3(0, 0.05, 0)
	add_child_autofree(h)
	return h


func test_strike_dashes_forward() -> void:
	var h := _humaid()
	await wait_physics_frames(5)
	var start: Vector3 = h.global_position
	h.strike()
	assert_true(h.is_dashing(), "dash starts with the swing")
	await wait_physics_frames(40)
	var moved: Vector3 = h.global_position - start
	assert_almost_eq(-moved.z, HumaidController.DASH_DISTANCE, 0.35, "lunges forward (-Z)")
	assert_almost_eq(moved.x, 0.0, 0.05)
	assert_false(h.is_dashing())
	assert_almost_eq(Vector2(h.velocity.x, h.velocity.z).length(), 0.0, 0.01, "stops after the lunge")


func test_dash_reaches_an_enemy_three_metres_away() -> void:
	var h := _humaid()
	var e := ENEMY.instantiate() as FieldEnemy
	e.enemy_id = &"t"
	e.patrol_radius = 0.0
	e.rng_seed = 3
	e.rotation.y = PI # facing away: it never sees him coming
	e.position = Vector3(0, 0.05, -3.0)
	add_child_autofree(e)
	watch_signals(e)
	await wait_physics_frames(5)
	h.strike()
	await wait_physics_frames(30)
	assert_signal_emit_count(e, "engaged", 1)
	assert_signal_emitted_with_parameters(e, "engaged", [e, &"advantage"])


func test_strike_on_cooldown_does_not_dash_again() -> void:
	var h := _humaid()
	await wait_physics_frames(5)
	h.strike()
	await wait_physics_frames(20) # 0.33 s at 60 Hz: dash over, cooldown (0.45 s) not
	var after_first: Vector3 = h.global_position
	h.strike() # still cooling down
	assert_false(h.is_dashing())
	await wait_physics_frames(10)
	assert_almost_eq(h.global_position.distance_to(after_first), 0.0, 0.05)


# --- M06 review #4 / #7 -------------------------------------------------------------------

func _crawler(pos: Vector3, id: StringName = &"t") -> FieldEnemy:
	var e := ENEMY.instantiate() as FieldEnemy
	e.enemy_id = id
	e.patrol_radius = 0.0
	e.rng_seed = 3
	e.rotation.y = PI
	e.position = pos
	add_child_autofree(e)
	return e


func test_strike_never_hits_through_a_wall() -> void:
	var h := _humaid()
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(4, 3, 0.3)
	cs.shape = bs
	wall.add_child(cs)
	wall.position = Vector3(0, 1.5, -1.0)
	add_child_autofree(wall)
	var e := _crawler(Vector3(0, 0.05, -1.9))
	watch_signals(e)
	await wait_physics_frames(5)
	h.strike()
	await wait_physics_frames(30)
	assert_signal_not_emitted(e, "engaged", "the wall is between them")


func test_one_swing_routs_at_most_one_enemy() -> void:
	var h := _humaid()
	var a := _crawler(Vector3(-0.4, 0.05, -1.4), &"a")
	var b := _crawler(Vector3(0.4, 0.05, -1.4), &"b")
	a.set_party_level(50)
	b.set_party_level(50)
	watch_signals(a)
	watch_signals(b)
	await wait_physics_frames(5)
	h.strike()
	await wait_physics_frames(30)
	var routs: int = 0
	for e: FieldEnemy in [a, b]:
		if get_signal_emit_count(e, "engaged") > 0 and get_signal_parameters(e, "engaged")[1] == &"rout":
			routs += 1
	assert_eq(routs, 1, "one swing routs one enemy (the other, touching him, is a normal contact)")


func test_disabling_input_disarms_the_swing() -> void:
	var h := _humaid()
	await wait_physics_frames(5)
	h.strike()
	h.input_enabled = false
	assert_false(h.is_striking(), "a hand-off disarms the swing")
	assert_false(h.claim_strike())
