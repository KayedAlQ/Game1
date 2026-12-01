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
