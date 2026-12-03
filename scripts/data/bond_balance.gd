class_name BondBalance
extends Resource
## Bond numbers (M13, design/gdd/majlis-bonds.md Formulas F1–F3). Proposed defaults; Kayed confirmed the
## words and that bonds only go up. Real tier numbers come in M21–M22, balance in M41.

@export var thresholds: Array[int] = [10, 25, 45, 70, 100] ## T: tier i reached at thresholds[i-1] points
@export var max_points: int = 100 ## P_max
@export var sit_gain: int = 2 ## G_sit: finishing a sitting (plus the choice's effect)
@export var quiet_gain: int = 1 ## G_repeat: a quiet evening
@export var max_effect: int = 3 ## a choice's effect is 0 … max_effect (never negative)
## One word per tier, 0 … n (Kayed 2026-12-03).
@export var words: Array[String] = ["Stranger", "Known", "Friendly", "Close", "Trusted", "Like family"]
## Bond people who aren't Well-quarter residents (id → name). Residents (data/residents) all have bonds.
@export var people: Dictionary = {"mahra": "Mahra", "umm_saif": "Umm Saif"}
