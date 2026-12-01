class_name ToonMaterial
extends RefCounted
## Shared toon + outline materials, outline hull nodes and group withering.
##
## - Materials are SHARED per (palette, index, group): hundreds of objects of the same colour in
##   the same district use one material, so withering a district updates a handful of materials.
## - Outlines are a child MeshInstance3D ("OutlineHull") sharing the mesh/skin, with shadow
##   casting OFF, so the hull never fattens shadows or adds shadow-pass draws (M02 review #3).

const TOON_SHADER_PATH: String = "res://assets/shaders/toon.gdshader"
const OUTLINE_SHADER_PATH: String = "res://assets/shaders/outline.gdshader"
const HULL_NAME: StringName = &"OutlineHull"
const UV_PALETTE: int = -1 ## Sample the palette by UV.x (palette-mapped models).
const DEFAULT_GROUP: StringName = &"default"

static var _toon_shader: Shader = preload(TOON_SHADER_PATH)
static var _outline_shader: Shader = preload(OUTLINE_SHADER_PATH)
static var _cache: Dictionary = {} # key String -> ShaderMaterial
static var _group_of: Dictionary = {} # key String -> StringName
static var _group_withered: Dictionary = {} # StringName -> float


## Shared toon material for palette entry `index` (clamped; UV_PALETTE allowed) in `group`.
static func material(palette: Texture2D, index: int, group: StringName = DEFAULT_GROUP) -> ShaderMaterial:
	return _lookup(palette, index, group, false)


## Shared outline material matching `material()` for the same arguments.
static func outline_material(palette: Texture2D, index: int, group: StringName = DEFAULT_GROUP) -> ShaderMaterial:
	return _lookup(palette, index, group, true)


## Sets the toon material on `mi` and adds/removes its shadowless outline hull. Idempotent.
static func apply(mi: MeshInstance3D, palette: Texture2D, index: int, outline: bool, group: StringName = DEFAULT_GROUP) -> void:
	mi.material_override = material(palette, index, group)
	var hull := mi.get_node_or_null(NodePath(HULL_NAME)) as MeshInstance3D
	if not outline:
		if hull:
			mi.remove_child(hull)
			hull.queue_free()
		return
	if hull == null:
		hull = MeshInstance3D.new()
		hull.name = HULL_NAME
		mi.add_child(hull)
	hull.mesh = mi.mesh
	hull.skin = mi.skin
	hull.skeleton = mi.skeleton
	hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hull.material_override = outline_material(palette, index, group)


## Sets `withered` (clamped 0–1) on every shared material in `group`, now and for later ones.
static func set_group_withered(group: StringName, value: float) -> void:
	var v: float = clampf(value, 0.0, 1.0)
	_group_withered[group] = v
	for key: String in _cache:
		if _group_of[key] == group:
			(_cache[key] as ShaderMaterial).set_shader_parameter("withered", v)


static func clear_cache() -> void:
	_cache.clear()
	_group_of.clear()
	_group_withered.clear()


static func _lookup(palette: Texture2D, index: int, group: StringName, outline: bool) -> ShaderMaterial:
	var size: int = palette.get_width()
	var idx: int = UV_PALETTE if index == UV_PALETTE else clampi(index, 0, size - 1)
	var key: String = "%d|%d|%s|%s" % [palette.get_rid().get_id(), idx, group, "o" if outline else "t"]
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = _outline_shader if outline else _toon_shader
	mat.set_shader_parameter("palette", palette)
	mat.set_shader_parameter("palette_size", size)
	mat.set_shader_parameter("palette_index", idx)
	mat.set_shader_parameter("withered", float(_group_withered.get(group, 0.0)))
	_cache[key] = mat
	_group_of[key] = group
	return mat
