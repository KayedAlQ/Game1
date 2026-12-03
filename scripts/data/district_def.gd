class_name DistrictDef
extends Resource
## A town district (M10): its names and fixed plots, in display order.

@export var id: StringName
@export var display_name: String ## "the Well quarter"
@export var local_name: String ## "Fereej al-Bir"
@export var plots: Array[PlotDef] = []
