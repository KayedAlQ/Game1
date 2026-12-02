extends GutTest
## FieldEnemy: sight (range + cone + line of sight), chase / give-up / patrol, contact openings.

const ENEMY := preload("res://scenes/dungeon/field_enemy.tscn")
const HUMAID := preload("res://scenes/player/humaid.tscn")

var _floor: StaticBody3D


func before_each() -> void:
	_floor = StaticBody3D.new()
	_floor.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(100, 0.4, 100)
	cs.shape = bs
	_floor.add_child(cs)
	_floor.position = Vector3(0, -0.2, 0)
	add_child_autofree(_floor)


## Enemy at the origin facing -Z (yaw 0), standing still (patrol radius 0).
func _enemy(yaw: float = 0.0) -> FieldEnemy:
	var e := ENEMY.instantiate() as FieldEnemy
	e.enemy_id = &"t"
	e.patrol_radius = 0.0
	e.rng_seed = 7
	e.give_up_time = 0.3
	e.rotation.y = yaw
	e.position = Vector3(0, 0.05, 0)
	add_child_autofree(e)
	return e


func _player(pos: Vector3) -> HumaidController:
	var h := HUMAID.instantiate() as HumaidController
	h.position = pos
	add_child_autofree(h)
	return h


func test_spots_player_then_walks_toward_him() -> void:
	var e := _enemy()
	var p := _player(Vector3(0, 0.05, -5))
	e.set_target(p)
	await wait_physics_frames(5)
	assert_eq(e.state_name(), &"alert", "first it notices him")
	assert_true(e.is_alert_shown(), "the ! pops up")
	assert_almost_eq(e.global_position.z, 0.0, 0.02, "stands still while noticing")
	await wait_physics_frames(int(FieldEnemy.ALERT_TIME * 60.0) + 10)
	assert_eq(e.state_name(), &"chase")
	assert_false(e.is_alert_shown())
	assert_lt(e.global_position.z, -0.1, "then comes toward him")


func test_chase_is_slower_than_walking() -> void:
	var e := _enemy()
	assert_lt(e.chase_speed, Locomotion.WALK_SPEED, "walking away must be able to escape")


func test_walking_away_escapes_a_chase() -> void:
	var e := _enemy()
	e.give_up_time = 2.5
	var p := _player(Vector3(0, 0.05, -4))
	e.set_target(p)
	await wait_physics_frames(int(FieldEnemy.ALERT_TIME * 60.0) + 10)
	assert_eq(e.state_name(), &"chase")
	watch_signals(e)
	var gap_before: float = p.global_position.distance_to(e.global_position)
	p.set_move_input(Vector2(0, 1)) # walk forward = -Z, away from the enemy
	await wait_physics_frames(180)
	assert_signal_not_emitted(e, "engaged")
	assert_gt(p.global_position.distance_to(e.global_position), gap_before)


func test_contact_while_striking_is_advantage() -> void:
	var e := _enemy()
	var p := _player(Vector3(0, 0.05, -0.6)) # enemy behind him: would be an ambush
	p.strike()
	watch_signals(e)
	await wait_physics_frames(3)
	assert_signal_emit_count(e, "engaged", 1)
	assert_signal_emitted_with_parameters(e, "engaged", [e, &"advantage"])


func test_ignores_player_behind_it() -> void:
	var e := _enemy()
	var p := _player(Vector3(0, 0.05, 5))
	e.set_target(p)
	await wait_physics_frames(10)
	assert_eq(e.state_name(), &"patrol")


func test_ignores_player_out_of_range() -> void:
	var e := _enemy()
	var p := _player(Vector3(0, 0.05, -20))
	e.set_target(p)
	await wait_physics_frames(5)
	assert_eq(e.state_name(), &"patrol")


func test_wall_between_blocks_sight() -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(6, 3, 0.4)
	cs.shape = bs
	wall.add_child(cs)
	wall.position = Vector3(0, 1.5, -2.5)
	add_child_autofree(wall)
	var e := _enemy()
	var p := _player(Vector3(0, 0.05, -5))
	e.set_target(p)
	await wait_physics_frames(10)
	assert_eq(e.state_name(), &"patrol")


func test_gives_up_then_returns_to_patrol_at_home() -> void:
	var e := _enemy()
	var p := _player(Vector3(0, 0.05, -5))
	e.set_target(p)
	await wait_physics_frames(int(FieldEnemy.ALERT_TIME * 60.0) + 5)
	assert_eq(e.state_name(), &"chase")
	p.global_position = Vector3(0, 0.05, -60) # far out of range
	await wait_physics_frames(10) # < give_up_time (0.3 s = 18 frames): still chasing
	assert_eq(e.state_name(), &"chase")
	await wait_physics_frames(20)
	assert_eq(e.state_name(), &"give_up")
	e.global_position = e.home() + Vector3(0.1, 0, 0) # back home
	await wait_physics_frames(3)
	assert_eq(e.state_name(), &"patrol")


func test_struck_engages_once_with_advantage() -> void:
	var e := _enemy()
	watch_signals(e)
	e.on_struck(null)
	e.on_struck(null)
	assert_signal_emit_count(e, "engaged", 1)
	assert_signal_emitted_with_parameters(e, "engaged", [e, &"advantage"])


func test_contact_from_behind_is_ambush_and_from_front_is_normal() -> void:
	# Humaid faces -Z. Enemy at the origin; player 0.6 m away.
	var behind := _enemy()
	var p := _player(Vector3(0, 0.05, -0.6)) # enemy is at +Z of the player = behind him
	watch_signals(behind)
	await wait_physics_frames(5)
	assert_signal_emit_count(behind, "engaged", 1)
	assert_signal_emitted_with_parameters(behind, "engaged", [behind, &"ambush"])
	behind.queue_free()
	p.queue_free()
	await wait_physics_frames(2)

	var front := _enemy()
	var p2 := _player(Vector3(0, 0.05, 0.6)) # enemy is at -Z of the player = in front
	watch_signals(front)
	await wait_physics_frames(5)
	assert_signal_emit_count(front, "engaged", 1)
	assert_signal_emitted_with_parameters(front, "engaged", [front, &"normal"])
	assert_not_null(p2)


func test_invulnerable_player_does_not_trigger_contact() -> void:
	var e := _enemy()
	var p := _player(Vector3(0, 0.05, 0.6))
	p.set_invulnerable(5.0)
	watch_signals(e)
	await wait_physics_frames(6)
	assert_signal_not_emitted(e, "engaged")


func test_outclassed_enemy_runs_away() -> void:
	var e := _enemy()
	e.set_party_level(e.level() + LevelGap.OUTCLASS)
	var p := _player(Vector3(0, 0.05, -4))
	e.set_target(p)
	await wait_physics_frames(int(FieldEnemy.ALERT_TIME * 60.0) + 30)
	assert_eq(e.state_name(), &"flee")
	assert_gt(e.global_position.z, 0.1, "moves away from him (+Z)")


func test_outclassed_enemy_struck_is_routed() -> void:
	var e := _enemy()
	e.set_party_level(e.level() + 10)
	watch_signals(e)
	e.on_struck(null)
	assert_signal_emitted_with_parameters(e, "engaged", [e, &"rout"])


func test_deadly_enemy_shows_red_alert_and_still_comes() -> void:
	var e := _enemy()
	e.level_override = 30
	e.set_party_level(1)
	assert_eq(e.threat(), &"deadly")
	assert_eq(e.alert_color(), FieldEnemy.DEADLY_COLOR)
	var p := _player(Vector3(0, 0.05, -5))
	e.set_target(p)
	await wait_physics_frames(int(FieldEnemy.ALERT_TIME * 60.0) + 10)
	assert_eq(e.state_name(), &"chase")


func test_even_enemy_is_yellow() -> void:
	var e := _enemy()
	e.set_party_level(e.level())
	assert_eq(e.threat(), &"even")
	assert_eq(e.alert_color(), FieldEnemy.ALERT_COLOR)


func test_cornered_fleeing_enemy_gives_up_instead_of_running_in_place() -> void:
	# M06 review #8: an enemy fleeing into a wall used to run in place forever.
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(30, 3, 0.4)
	cs.shape = bs
	wall.add_child(cs)
	wall.position = Vector3(0, 1.5, 0.8) # right behind the enemy (it flees toward +Z)
	add_child_autofree(wall)
	var e := _enemy()
	e.set_party_level(e.level() + 10)
	var p := _player(Vector3(0, 0.05, -3))
	e.set_target(p)
	var states: Dictionary = {}
	for i in 60 * 6:
		await wait_physics_frames(1)
		states[e.state_name()] = true
		if e.state_name() == &"give_up" or e.state_name() == &"patrol":
			break
	assert_true(states.has(&"flee"), "it tried to flee")
	assert_true(e.state_name() == &"give_up" or e.state_name() == &"patrol" \
		or absf(e.global_position.x) > 1.0, "it slid away along the wall or gave up")


func test_chase_heads_for_last_seen_point_when_sight_is_lost() -> void:
	var e := _enemy()
	e.give_up_time = 5.0
	var p := _player(Vector3(0, 0.05, -5))
	e.set_target(p)
	await wait_physics_frames(int(FieldEnemy.ALERT_TIME * 60.0) + 5)
	assert_eq(e.state_name(), &"chase")
	p.global_position = Vector3(0, 0.05, -40) # vanishes far away
	await wait_physics_frames(90)
	assert_gt(e.global_position.z, -6.0, "went to where it last saw him, not off after him")
