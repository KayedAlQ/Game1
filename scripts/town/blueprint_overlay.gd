class_name BlueprintOverlay
extends Node3D
## Al-Muhsin's blueprints as a glowing ghost over the Well quarter (M12, design/gdd/residents-seal.md
## R6): the building he drew on each plot, the channel he drew from the falaj head to the Well, and
## where he puts his chosen household. Toggled with [B]/(Y) in town. A suggestion only: building is
## free, and following it gives no hidden bonus (Kayed 2026-12-03).

var district: DistrictDef
var _mat: StandardMaterial3D


func setup(d: DistrictDef) -> void:
	district = d
	name = "BlueprintOverlay"


func _ready() -> void:
	visible = false
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(0.98, 0.82, 0.35, 0.28)
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bp: BlueprintDef = ResidentData.blueprint(String(district.id))
	if bp == null:
		return
	for plot: Variant in bp.buildings:
		var p: PlotDef = TownData.plot(String(plot))
		var b: BuildingDef = TownData.building(String(bp.buildings[plot]))
		if p == null or b == null:
			continue
		var fp: Vector2 = {&"small": Vector2(6, 6), &"medium": Vector2(8, 8), &"large": Vector2(10, 10)}.get(p.size, Vector2(6, 6))
		var h: float = 3.2 if b.category != &"garden" else 1.2
		var ghost := MeshInstance3D.new()
		ghost.name = "Ghost_" + String(plot)
		var bm := BoxMesh.new()
		bm.size = Vector3(fp.y - 1.6, h, fp.x - 1.6) # lots face the street sideways (width along Z)
		ghost.mesh = bm
		ghost.material_override = _mat
		ghost.position = p.position + Vector3(0, h * 0.5 + 0.05, 0)
		add_child(ghost)
		var tag := _label(p.position + Vector3(0, h + 1.0, 0), "Al-Muhsin: " + b.display_name)
		tag.name = "GhostLabel_" + String(plot)
	for c: Vector2i in bp.channel:
		var strip := MeshInstance3D.new()
		strip.name = "GhostChannel"
		var sm := BoxMesh.new()
		sm.size = Vector3(0.9, 0.05, district.cell_size)
		strip.mesh = sm
		strip.material_override = _mat
		strip.position = FalajGrid.cell_center(district, c) + Vector3(0, 0.3, 0)
		add_child(strip)
	var homes: Dictionary = {}
	for rid: Variant in bp.homes:
		var plot2: String = String(bp.homes[rid])
		if not homes.has(plot2):
			homes[plot2] = []
		homes[plot2].append(ResidentData.name_of(String(rid)))
	for plot3: String in homes:
		var p3: PlotDef = TownData.plot(plot3)
		if p3:
			_label(p3.position + Vector3(0, 5.6, 0), "for " + ", ".join(homes[plot3]))
	_label(FalajGrid.cell_center(district, district.well_cell) + Vector3(0, 2.6, 0), "Al-Muhsin: water to the Well")


func toggle() -> bool:
	visible = not visible
	return visible


func _label(at: Vector3, text: String) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = at
	l.pixel_size = 0.006
	l.font_size = 40
	l.outline_size = 10
	l.modulate = Color(1.0, 0.86, 0.45)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	add_child(l)
	return l
