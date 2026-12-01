extends GutTest
## M05 playtest: third-person battle camera behind + above the acting hero, facing the enemies.

const BATTLE := preload("res://scenes/battle/battle.tscn")


func test_camera_sits_behind_and_above_the_party_facing_enemies() -> void:
	var b := BATTLE.instantiate() as BattleController
	b.auto_route = false
	b.randomize_seed = false
	b.rng_seed = 5
	b.anim_speed = 12.0
	add_child_autofree(b)
	for i in 120:
		var u: BattleUnit = b.engine().current_actor()
		if u and u.side == &"party" and not b.is_animating():
			break
		await wait_process_frames(1)
	await wait_seconds(0.2) # let the camera glide in
	var cam := b.get_node("Camera3D") as Camera3D
	assert_lt(cam.global_position.x, BattleController.PARTY_X, "behind the party line")
	assert_gt(cam.global_position.y, 1.5, "above the heroes")
	assert_gt(-cam.global_basis.z.x, 0.5, "looking toward the enemies (+X)")
	assert_lt(cam.global_position.distance_to(Vector3(BattleController.PARTY_X, 0, 0)), 8.0, "close to the heroes")
