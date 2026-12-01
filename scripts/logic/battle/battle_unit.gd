class_name BattleUnit
extends RefCounted
## A combatant's live state in one battle.

var def: CombatantDef
var side: StringName ## &"party" | &"enemy"
var index: int ## position in its line-up
var hp: int
var grit: int
var statuses: Dictionary = {} ## StringName → remaining turns


func _init(d: CombatantDef, s: StringName, i: int) -> void:
	def = d
	side = s
	index = i
	hp = d.max_hp
	grit = d.max_grit


func alive() -> bool:
	return hp > 0


func key() -> String:
	return "%s_%d" % [side, index]
