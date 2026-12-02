class_name Layer1SectionALayout
extends RefCounted
## Layer 1, section A: "the old market street" (M08 grey-box). Metres; x east, z south (Humaid
## faces -Z = north). Heights: 0 = street level, -3 = the sunken lower street and canal.
##
##   Plaza P (entrance, the Well rope) ── street N ── Junction J ──(chasm C)── ledge L
##        rails along the canal edge        │ LADDER (canal → J)   │ west alley W   │ stairs S1
##   canal K (−3, east) ── RUBBLE (brace) ── lower street D (−3) ── stairs S3 ── W (north end)
##
## First time down: P → N → J → W → S3 → D (the long way round).
## Shortcuts back to the entrance are BUILT FREELY (M08 playtest): e.g. a bridge over the chasm
## (D → S1 → L → J → N → P) or, once the rubble is braced, a ladder up the canal wall into the
## junction (D → K → J → N → P). Ladders fit any cliff, bridges any short gap, safe-room doors any wall.

const BRACE: StringName = &"l1a_brace" ## the canal rubble (a fixed site: rubble is where it is)
## Free-building examples the tests use (build mode can place these and many others).
const SHORTCUT_BRIDGE: String = "bridge@0,-7>0,-3" ## over the junction chasm (ledge ↔ junction)
const SHORTCUT_LADDER: String = "ladder@5,-3>4,-3" ## canal wall up into the junction

## Fun rooms (M08 playtest): the old coffee house (design), a lost potter (people), a crawler
## nest (monsters + reward) and a storeroom loft you can only reach by building a ladder.
const COFFEE_HOUSE: Rect2 = Rect2(-16, 20, 8, 8)
const PEOPLE_ROOM: Rect2 = Rect2(-36, -16, 8, 8)
const NEST: Rect2 = Rect2(-14, -52, 12, 10)
const LOFT: Rect2 = Rect2(-10, 8, 8, 8) ## +3 m above the street: a ladder from the street gets you in
const LOFT_H: float = 3.0
const POTTER: Vector3 = Vector3(-33, 0, -12)
const NEST_CHEST: Vector3 = Vector3(-8, -3, -50)
const LOFT_CHEST: Vector3 = Vector3(-7, 3, 11)

## Salvage piles (M09): id, item, amount, position. Each comes back next in-game week.
const SALVAGE: Array = [
	["l1a_s_timber_plaza", "old_timber", 3, Vector3(5, 0, 20)],
	["l1a_s_timber_alley", "old_timber", 3, Vector3(-20, 0, 0)],
	["l1a_s_timber_canal", "old_timber", 3, Vector3(13, -3, 20)],
	["l1a_s_rope_alley", "rope", 2, Vector3(-24, 0, -20)],
	["l1a_s_rope_lower", "rope", 2, Vector3(6, -3, -38)],
	["l1a_s_nails_lower", "iron_nails", 2, Vector3(-14, -3, -38)],
	["l1a_s_nails_junction", "iron_nails", 2, Vector3(7, 0, 2)],
	["l1a_s_coral_ledge", "coral_stone", 2, Vector3(0, 0, -16)],
	["l1a_s_coral_workshop", "coral_stone", 2, Vector3(-34, 0, -9)],
	["l1a_s_coral_canal", "coral_stone", 2, Vector3(13, -3, -10)],
]

const SPAWN: Vector3 = Vector3(1, 0, 25)
const WELL_EXIT: Vector3 = Vector3(-3, 0, 27)
const SUPPLIES: Vector3 = Vector3(5, 0, 27)
const REST_SITE: Vector3 = Vector3(-7, 0, -3)
const DEEP_POINT: Vector3 = Vector3(1, -3, -35) ## the far end of the lower street


static func build() -> DungeonLayout:
	var l := DungeonLayout.new()
	l.add_floor(-6, 18, 10, 30, 0.0)       # P plaza (entrance)
	l.add_floor(-2, 4, 2, 18, 0.0)         # N street
	l.add_floor(-10, -6, 10, 4, 0.0)       # J junction
	l.add_floor(-26, -2, -10, 2, 0.0)      # W alley (west)
	l.add_floor(-26, -24, -22, -2, 0.0)    # W alley (north)
	l.add_stair(-26, -30, -22, -24, -3.0, 0.0, Vector2i(0, 1)) # S3: down to the north
	l.add_floor(-26, -40, 16, -30, -3.0)   # D lower street
	l.add_pit(-4, -12, 4, -6)              # C chasm
	l.add_floor(-4, -18, 4, -12, 0.0)      # L ledge
	l.add_stair(-2, -24, 2, -18, -3.0, 0.0, Vector2i(0, 1)) # S1: ledge down to the north
	l.add_floor(-2, -30, 2, -24, -3.0)     # connector to D
	l.add_floor(10, -30, 16, 30, -3.0)     # K canal (east side, along J and P)
	l.add_rubble(BRACE, 10, -30, 16, -28)
	# Fun rooms, each through a one-cell doorway.
	l.add_floor(COFFEE_HOUSE.position.x, COFFEE_HOUSE.position.y, COFFEE_HOUSE.end.x, COFFEE_HOUSE.end.y, 0.0)
	l.add_floor(-8, 22, -6, 24, 0.0)       # coffee house door onto the plaza
	l.add_floor(PEOPLE_ROOM.position.x, PEOPLE_ROOM.position.y, PEOPLE_ROOM.end.x, PEOPLE_ROOM.end.y, 0.0)
	l.add_floor(-28, -14, -26, -12, 0.0)   # doorway from the west alley
	l.add_floor(NEST.position.x, NEST.position.y, NEST.end.x, NEST.end.y, -3.0)
	l.add_floor(-10, -42, -8, -40, -3.0)   # the nest's mouth on the lower street
	for c in DungeonLayout.cells_in(NEST.position.x, NEST.position.y, NEST.end.x, NEST.end.y):
		l.no_build[c] = true # no safe room inside a nest
	l.add_floor(LOFT.position.x, LOFT.position.y, LOFT.end.x, LOFT.end.y, LOFT_H) # beside street N (x = −2)
	l.add_rail(8, -6, 10, 4, Vector2i(1, 0))   # junction edge over the canal
	l.add_rail(8, 18, 10, 30, Vector2i(1, 0))  # plaza edge over the canal
	return l
