class_name WorkerDef
extends Resource
## Someone who works on town construction (M10, town-district.md R7). In M12 each worker is also a
## resident; M10 needs only the role. Role builder = leads a build (2 work points a shift);
## role helper = the stand-in neighbours who help on medium/large builds (1 point a shift).

@export var id: StringName
@export var display_name: String
@export var role: StringName = &"helper" ## builder | falaj_keeper | helper
@export var job_line: String ## what they do now, shown in the helper list: "mends nets"
@export var present_from_day: int = 1
