class_name Progress
extends RefCounted
## Party level and XP in GameState.data["progress"] (saved, schema v4). The XP → level curve and
## per-member levels arrive in M18; until then the level only drives field level gaps (LevelGap)
## and XP just accumulates.

const MAX_LEVEL: int = 99


static func level() -> int:
	return clampi(int((GameState.data["progress"] as Dictionary).get("level", 1)), 1, MAX_LEVEL)


static func set_level(value: int) -> void:
	GameState.data["progress"]["level"] = clampi(value, 1, MAX_LEVEL)


static func xp() -> int:
	return maxi(0, int((GameState.data["progress"] as Dictionary).get("xp", 0)))


static func add_xp(amount: int) -> void:
	GameState.data["progress"]["xp"] = xp() + maxi(0, amount)
