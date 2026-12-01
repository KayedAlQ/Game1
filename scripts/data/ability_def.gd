class_name AbilityDef
extends Resource
## One battle action: attack, skill, item use or guard. Pure data.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
## &"attack" | &"skill" | &"item" | &"guard" (command-menu grouping)
@export var kind: StringName = &"attack"
## &"single_enemy" | &"all_enemies" | &"single_ally" | &"all_allies" | &"self"
@export var target: StringName = &"single_enemy"
## &"damage" | &"heal" | &"guard" | &"stun" (stun = damage + chance to stun)
@export var effect: StringName = &"damage"
@export var power: int = 10
## Which stats apply: &"physical" (attack vs defense) or &"magic" (magic vs resistance)
@export var stat: StringName = &"physical"
@export var element: StringName = &"none"
@export_range(0.0, 1.0) var accuracy: float = 1.0
@export_range(0.0, 1.0) var status_chance: float = 0.0
@export var cost: int = 0
## &"grit" (non-magic, regenerates per turn). &"echo" arrives in M15.
@export var cost_resource: StringName = &"grit"
## For items: the inventory id consumed per use.
@export var item_id: StringName
@export var tags: Array[StringName] = []


const TARGETS: Array[StringName] = [&"single_enemy", &"all_enemies", &"single_ally", &"all_allies", &"self"]
const EFFECTS: Array[StringName] = [&"damage", &"heal", &"guard", &"stun"]
const RESOURCES: Array[StringName] = [&"grit"] ## &"echo" joins in M15


## "" if this ability can be resolved by the engine, else the reason (M05 review #2).
func validate() -> String:
	if not TARGETS.has(target):
		return "unknown target '%s'" % target
	if not EFFECTS.has(effect):
		return "unknown effect '%s'" % effect
	if cost < 0:
		return "negative cost"
	if cost > 0 and not RESOURCES.has(cost_resource):
		return "unknown cost resource '%s'" % cost_resource
	if power < 0:
		return "negative power"
	return ""
