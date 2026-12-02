class_name BuiltRooms
extends RefCounted
## Factory for the rooms built through wall doors (M08 playtest 2). Kind ids match
## DungeonLayout.ROOM_KINDS ("door" = the safe room).


static func make(kind: String, scene_key: String) -> PocketRoom:
	var r: PocketRoom
	match kind:
		"door": r = SafeRoom.new()
		"pit": r = PitRoom.new()
		"shelter": r = ShelterRoom.new()
		"maqha": r = MaqhaRoom.new()
		"store": r = StoreRoom.new()
		_: return null
	r.name = "Room_" + kind
	r.scene_key = scene_key
	return r
