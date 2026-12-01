class_name SafeSpot
extends Interactable
## A safe spot (M06 playtest): a clay water jar (jahla) on a palm-frond mat, warm light.
## Opens the SafeSpotMenu: Rest (the ONLY way Grit comes back) · Save (the ONLY place to save)
## · Go back to town · Leave. Safe rooms built around these come with the dungeon layers.

signal rested
signal town_requested

@export var title: String = "Water jar"
@export var town_exit: bool = true ## false in town itself

var menu: SafeSpotMenu

const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")


func _ready() -> void:
	if prompt_text == "Inspect":
		prompt_text = "Safe spot"
	if get_node_or_null("CollisionShape3D") == null:
		var cs := CollisionShape3D.new()
		cs.name = "CollisionShape3D"
		var sphere := SphereShape3D.new()
		sphere.radius = 0.9
		cs.shape = sphere
		cs.position = Vector3(0, 0.5, 0)
		add_child(cs)
	super()
	_build_visual()
	menu = SafeSpotMenu.new()
	menu.name = "SafeSpotMenu"
	add_child(menu)
	menu.rested.connect(func() -> void: rested.emit())
	menu.town_requested.connect(func() -> void: town_requested.emit())


func interact(by: Node) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.open(title, town_exit)
	super(by)


func interaction_point() -> Vector3:
	return global_position + Vector3.UP * 0.5


func _build_visual() -> void:
	var mat := MeshInstance3D.new()
	mat.name = "Mat"
	var box := BoxMesh.new()
	box.size = Vector3(1.4, 0.04, 1.0)
	mat.mesh = box
	mat.position = Vector3(0, 0.02, 0)
	add_child(mat)
	ToonMaterial.apply(mat, PALETTE, 5, false, &"rest") # brass/straw
	var jar := MeshInstance3D.new()
	jar.name = "Jar"
	var body := SphereMesh.new()
	body.radius = 0.28
	body.height = 0.62
	jar.mesh = body
	jar.position = Vector3(0.25, 0.33, 0)
	add_child(jar)
	ToonMaterial.apply(jar, PALETTE, 1, true, &"rest") # terracotta
	var neck := MeshInstance3D.new()
	neck.name = "Neck"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.1
	cyl.bottom_radius = 0.13
	cyl.height = 0.16
	neck.mesh = cyl
	neck.position = Vector3(0.25, 0.7, 0)
	add_child(neck)
	ToonMaterial.apply(neck, PALETTE, 1, true, &"rest")
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = Color(1.0, 0.78, 0.5)
	glow.light_energy = 0.8
	glow.omni_range = 3.0
	glow.shadow_enabled = false
	glow.position = Vector3(0, 1.0, 0)
	add_child(glow)
