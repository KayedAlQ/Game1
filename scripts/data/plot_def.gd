class_name PlotDef
extends Resource
## A fixed building plot in a district (M10, town-district.md R3/R4). The player decides WHAT
## goes on it; where it is never changes.

@export var id: StringName
@export var district_id: StringName
@export var size: StringName = &"small" ## small | medium | large
@export var allowed_categories: Array[StringName] = []
@export var start_building: StringName = &"" ## standing on day 1, or empty
@export var start_lived_in: bool = false ## the day-1 house has people in it (no replace/remove until M12)
@export var start_people: int = 0 ## how many live there on day 1 (shown; residents are M12's)
@export var position: Vector3 ## lot centre in the town scene
@export var facing: float = 0.0 ## yaw (radians) of the lot's front, toward the street
@export var fixed: bool = false ## M13: its one building is rebuilt/repaired, never replaced or removed (the majlis)
