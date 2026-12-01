class_name CombatantDef
extends Resource
## Shared stats for party members and enemies. Pure data.

@export var id: StringName
@export var display_name: String
@export var max_hp: int = 50
@export var max_grit: int = 10
@export var attack: int = 10
@export var defense: int = 8
@export var magic: int = 10
@export var resistance: int = 8
@export var speed: int = 5
@export var abilities: Array[AbilityDef] = []
@export var weak: Array[StringName] = []
@export var resist: Array[StringName] = []
## Placeholder look until real models (palette index in town.png)
@export var palette_index: int = 0
