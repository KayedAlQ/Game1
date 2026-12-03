class_name ChecklistItemDef
extends Resource
## One item on a district's checklist (M12, design/gdd/residents-seal.md R8). It ticks by itself
## while its condition is true (and can lose the tick); its one-time rewards are given once.

@export var id: StringName
@export var district_id: StringName = &"fereej_al_bir"
@export var kind: StringName = &"wish" ## wish | need | story | hidden
@export var text: String ## plain words: "A workshop to mend nets in"
@export var condition: StringName ## see ChecklistRules.CONDITIONS
@export var params: Dictionary = {}
@export var resident_id: StringName ## wishes: whose wish
@export var step: int = 0 ## wishes: the place in that resident's chain (0, 1, 2)
@export var reward_building: StringName ## story/hidden: a building it unlocks (once)
@export var reveal_flag: StringName ## hidden: the flag that reveals it (set by a find in the dungeon)
