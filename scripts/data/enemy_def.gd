class_name EnemyDef
extends CombatantDef
## An enemy: stats + AI weights + rewards.

## ability id → weight for the weighted-random AI (missing = 1.0)
@export var ai_weights: Dictionary = {}
@export var level: int = 1 ## compared with the party level for field behaviour (LevelGap)
@export var xp: int = 10
## item id → count dropped on victory
@export var loot: Dictionary = {}
