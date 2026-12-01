class_name LevelGap
extends RefCounted
## How a field enemy relates to the party's level (M06 playtest, Kayed):
##   &"outclassed": party is OUTCLASS+ levels above → it runs away; a first strike wins outright.
##   &"deadly":     enemy is DANGER+ levels above   → red "!" (too strong); behaves as normal otherwise.
##   &"even":       anything between                → normal.

const OUTCLASS: int = 5
const DANGER: int = 5


static func classify(party_level: int, enemy_level: int) -> StringName:
	var gap: int = party_level - enemy_level
	if gap >= OUTCLASS:
		return &"outclassed"
	if -gap >= DANGER:
		return &"deadly"
	return &"even"
