class_name SealBalance
extends Resource
## Seal strength numbers (M12, design/gdd/residents-seal.md F1–F6). Kayed confirmed the shape
## S = gate × (70% fit + 30% checklist) − small penalty, the ramp gate and the 25/50/75 bands.

@export var w_lo: float = 0.25 ## ramp: 0 at or below this water coverage
@export var w_hi: float = 0.9 ## ramp: full at or above this
@export var a_home: float = 0.35
@export var a_work: float = 0.30
@export var a_water: float = 0.20
@export var a_likes: float = 0.15
@export var partial_match: float = 0.5 ## a home/job of another type than they'd like
@export var l_bonus: float = 0.05 ## light role
@export var c_w: float = 0.30 ## checklist share
@export var p_wish: float = 1.0
@export var p_need: float = 2.0
@export var p_story: float = 3.0
@export var p_hidden: float = 2.0
@export var p_unhoused: float = 0.02
@export var p_jobless: float = 0.01
@export var p_cap: float = 0.10
@export var bond_per_wish: int = 4 ## G_wish (majlis-bonds.md)
@export var bands: Array[int] = [25, 50, 75] ## Crumbling < 25 ≤ Fragile < 50 ≤ Holding < 75 ≤ Strong
