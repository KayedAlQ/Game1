class_name BlueprintDef
extends Resource
## Al-Muhsin's blueprints for a district (M12, design/gdd/residents-seal.md R6–R7): a good layout
## with no hidden bonus. The game records how closely the player follows it (for the endings only).

@export var district_id: StringName
@export var buildings: Dictionary = {} ## plot id → building id
@export var channel: Array[Vector2i] = [] ## the channel he draws, from the falaj head to the Well
@export var homes: Dictionary = {} ## favoured resident id → plot id he gives them
