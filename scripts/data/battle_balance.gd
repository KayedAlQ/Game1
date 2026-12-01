class_name BattleBalance
extends Resource
## Every tunable battle number (data/balance/battle.tres). Defaults = shipped values.

@export_range(0.0, 0.5) var variance: float = 0.1 ## ± random spread on damage
@export_range(0.0, 1.0) var crit_chance: float = 0.05
@export var crit_mult: float = 1.5
@export var weak_mult: float = 1.5
@export var resist_mult: float = 0.5
@export var guard_mult: float = 0.5
@export var grit_regen: int = 0 ## Grit regained per own turn. 0 [Kayed, M05 playtest]: Grit doesn't refill in a fight
@export var stun_turns: int = 1
@export var heal_magic_scale: float = 0.1 ## skill heals: power × magic × scale (items heal = power)
