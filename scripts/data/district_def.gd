class_name DistrictDef
extends Resource
## A town district (M10): its names and fixed plots, in display order.

@export var id: StringName
@export var display_name: String ## "the Well quarter"
@export var local_name: String ## "Fereej al-Bir"
@export var plots: Array[PlotDef] = []

## The falaj routing grid (M11, design/gdd/falaj-routing.md R1): square cells of `cell_size` m;
## cell (0, 0) is centred at `grid_origin`, i runs toward +X and j toward -Z (up the quarter).
@export var grid_origin: Vector3
@export var grid_size: Vector2i
@export var cell_size: float = 2.0
@export var falaj_heads: Array[Vector2i] = [] ## where the water arrives (authored, fixed)
@export var well_cell: Vector2i ## the Well: a destination ("water to the Well")
@export var head_capacity: int = 6 ## C: most destinations one head waters (Kayed 2026-12-03)
@export var board_position: Vector3 ## Hamdan's planning board
