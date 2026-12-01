class_name BattleBalance
extends Resource
## Every tunable battle number. The SHIPPED values live in data/balance/battle.tres (written
## explicitly by tools/make_battle_data.gd). Script defaults are deliberately NEUTRAL (no spread,
## no crits, ×1 multipliers) so changing code can never silently rebalance the game (M05 review #6).

@export_range(0.0, 0.5) var variance: float = 0.0 ## ± random spread on damage (shipped 0.1)
@export_range(0.0, 1.0) var crit_chance: float = 0.0 ## (shipped 0.05)
@export var crit_mult: float = 1.0 ## (shipped 1.5)
@export var weak_mult: float = 1.0 ## (shipped 1.5)
@export var resist_mult: float = 1.0 ## (shipped 0.5)
@export var guard_mult: float = 1.0 ## (shipped 0.5)
@export var grit_regen: int = 0 ## Grit regained per own turn. 0 [Kayed, M05 playtest]: Grit doesn't refill in a fight
@export var stun_turns: int = 0 ## (shipped 1)
@export var heal_magic_scale: float = 0.0 ## skill heals: power × magic × scale; items heal = power (shipped 0.1)

const SHIPPED_PATH: String = "res://data/balance/battle.tres"
