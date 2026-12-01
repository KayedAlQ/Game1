extends GutTest
## ToonMaterial: shared toon/outline materials, outline hull nodes, group withering.

const PALETTE_PATH := "res://assets/textures/palettes/town.png"

var palette: Texture2D


func before_all() -> void:
	palette = load(PALETTE_PATH)


func before_each() -> void:
	ToonMaterial.clear_cache()


func test_palette_strip_shape() -> void:
	assert_not_null(palette, "town palette exists")
	assert_eq(palette.get_height(), 1, "1 px tall strip")
	assert_between(palette.get_width(), 8, 12, "8–12 colours")


func test_material_uniforms() -> void:
	var mat: ShaderMaterial = ToonMaterial.material(palette, 3)
	assert_eq(mat.shader.resource_path, ToonMaterial.TOON_SHADER_PATH)
	assert_eq(mat.get_shader_parameter("palette"), palette)
	assert_eq(mat.get_shader_parameter("palette_index"), 3)
	assert_eq(mat.get_shader_parameter("palette_size"), palette.get_width())
	assert_null(mat.next_pass, "outlines are separate nodes, never next_pass")


func test_index_clamped_but_uv_mode_kept() -> void:
	assert_eq(ToonMaterial.material(palette, 99).get_shader_parameter("palette_index"), palette.get_width() - 1)
	assert_eq(ToonMaterial.material(palette, -4).get_shader_parameter("palette_index"), 0)
	assert_eq(ToonMaterial.material(palette, ToonMaterial.UV_PALETTE).get_shader_parameter("palette_index"), -1)
	assert_eq(ToonMaterial.outline_material(palette, ToonMaterial.UV_PALETTE).get_shader_parameter("palette_index"), -1)


func test_materials_are_shared_per_key() -> void:
	assert_same(ToonMaterial.material(palette, 2), ToonMaterial.material(palette, 2))
	assert_same(ToonMaterial.outline_material(palette, 2), ToonMaterial.outline_material(palette, 2))
	assert_ne(ToonMaterial.material(palette, 2), ToonMaterial.material(palette, 3))
	assert_ne(ToonMaterial.material(palette, 2, &"district_a"), ToonMaterial.material(palette, 2, &"district_b"))


func test_apply_adds_shadowless_outline_hull() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = SphereMesh.new()
	add_child_autofree(mi)
	ToonMaterial.apply(mi, palette, 5, true)
	assert_eq(mi.material_override, ToonMaterial.material(palette, 5))
	var hull := mi.get_node_or_null(NodePath(ToonMaterial.HULL_NAME)) as MeshInstance3D
	assert_not_null(hull, "hull child exists")
	assert_eq(hull.mesh, mi.mesh)
	assert_eq(hull.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "hull never casts shadows")
	assert_eq(hull.material_override, ToonMaterial.outline_material(palette, 5))


func test_apply_is_idempotent_and_removable() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = SphereMesh.new()
	add_child_autofree(mi)
	ToonMaterial.apply(mi, palette, 1, true)
	ToonMaterial.apply(mi, palette, 1, true)
	var hulls: int = 0
	for c in mi.get_children():
		if c.name == ToonMaterial.HULL_NAME:
			hulls += 1
	assert_eq(hulls, 1, "no duplicate hulls")
	ToonMaterial.apply(mi, palette, 1, false)
	await wait_process_frames(1)
	assert_null(mi.get_node_or_null(NodePath(ToonMaterial.HULL_NAME)))


func test_group_withered_updates_shared_materials_only_in_group() -> void:
	var a: ShaderMaterial = ToonMaterial.material(palette, 0, &"a")
	var a_out: ShaderMaterial = ToonMaterial.outline_material(palette, 0, &"a")
	var b: ShaderMaterial = ToonMaterial.material(palette, 0, &"b")
	ToonMaterial.set_group_withered(&"a", 0.6)
	assert_almost_eq(a.get_shader_parameter("withered"), 0.6, 0.0001)
	assert_almost_eq(a_out.get_shader_parameter("withered"), 0.6, 0.0001)
	assert_almost_eq(float(b.get_shader_parameter("withered") if b.get_shader_parameter("withered") != null else 0.0), 0.0, 0.0001)
	ToonMaterial.set_group_withered(&"a", 3.0)
	assert_almost_eq(a.get_shader_parameter("withered"), 1.0, 0.0001)


func test_new_material_in_withered_group_starts_withered() -> void:
	ToonMaterial.set_group_withered(&"g", 0.8)
	assert_almost_eq(ToonMaterial.material(palette, 4, &"g").get_shader_parameter("withered"), 0.8, 0.0001)
	assert_almost_eq(ToonMaterial.outline_material(palette, 4, &"g").get_shader_parameter("withered"), 0.8, 0.0001)
