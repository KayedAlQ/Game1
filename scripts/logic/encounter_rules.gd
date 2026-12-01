class_name EncounterRules
extends RefCounted
## Who opens a battle started from the field (M06). Pure.
##   Humaid's strike connects first      → &"advantage" (party acts first)
##   enemy touches him from his rear third (angle from his facing > 120°) → &"ambush"
##   any other contact                   → &"normal"

const REAR_ARC_DEG: float = 135.0 ## M06 playtest: was 120° (too many ambushes)


static func opening(struck_first: bool, player_facing: Vector3, to_enemy: Vector3) -> StringName:
	if struck_first:
		return &"advantage"
	var f := Vector2(player_facing.x, player_facing.z)
	var e := Vector2(to_enemy.x, to_enemy.z)
	if f.length_squared() < 1e-6 or e.length_squared() < 1e-6:
		return &"normal"
	var angle: float = rad_to_deg(f.angle_to(e))
	return &"ambush" if absf(angle) > REAR_ARC_DEG else &"normal"
