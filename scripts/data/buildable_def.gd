class_name BuildableDef
extends Resource
## A kind of dungeon structure Humaid can build (M08): ladder, rope bridge, brace, rest spot.

@export var id: StringName
@export var display_name: String
@export var verb: String = "Build" ## shown in the prompt: "Build the ladder", "Brace the rubble"
@export var object_text: String = "" ## "the ladder"
@export var cost: Dictionary = {} ## item id → count
@export var done_text: String = "" ## shown once it's built
