extends GutTest
## ToonMaterial: factory + withered control for the toon shader and its outline pass.

const PALETTE_PATH := "res://assets/textures/palettes/town.png"

var palette: Texture2D


func before_all() -> void:
	palette = load(PALETTE_PATH)


func test_palette_strip_shape() -> void:
	assert_not_null(palette, "town palette exists")
	assert_eq(palette.get_height(), 1, "1 px tall strip")
	assert_between(palette.get_width(), 8, 12, "8–12 colours")


func test_make_sets_shader_and_uniforms() -> void:
	var mat: ShaderMaterial = ToonMaterial.make(palette, 3, false)
	assert_eq(mat.shader.resource_path, ToonMaterial.TOON_SHADER_PATH)
	assert_eq(mat.get_shader_parameter("palette"), palette)
	assert_eq(mat.get_shader_parameter("palette_index"), 3)
	assert_eq(mat.get_shader_parameter("palette_size"), palette.get_width())
	assert_null(mat.next_pass, "no outline when outline=false")


func test_make_with_outline_adds_next_pass() -> void:
	var mat: ShaderMaterial = ToonMaterial.make(palette, 5, true)
	var outline := mat.next_pass as ShaderMaterial
	assert_not_null(outline)
	assert_eq(outline.shader.resource_path, ToonMaterial.OUTLINE_SHADER_PATH)
	assert_eq(outline.get_shader_parameter("palette_index"), 5, "outline colour comes from the same palette entry")


func test_palette_index_is_clamped() -> void:
	var mat: ShaderMaterial = ToonMaterial.make(palette, 99, false)
	assert_eq(mat.get_shader_parameter("palette_index"), palette.get_width() - 1)
	mat = ToonMaterial.make(palette, -4, false)
	assert_eq(mat.get_shader_parameter("palette_index"), 0)


func test_set_withered_updates_both_passes_and_clamps() -> void:
	var mat: ShaderMaterial = ToonMaterial.make(palette, 0, true)
	ToonMaterial.set_withered(mat, 0.6)
	assert_almost_eq(mat.get_shader_parameter("withered"), 0.6, 0.0001)
	assert_almost_eq((mat.next_pass as ShaderMaterial).get_shader_parameter("withered"), 0.6, 0.0001)
	ToonMaterial.set_withered(mat, 3.0)
	assert_almost_eq(mat.get_shader_parameter("withered"), 1.0, 0.0001)


func test_set_outline_toggles_next_pass() -> void:
	var mat: ShaderMaterial = ToonMaterial.make(palette, 2, true)
	ToonMaterial.set_outline(mat, false)
	assert_null(mat.next_pass)
	ToonMaterial.set_outline(mat, true)
	assert_not_null(mat.next_pass)
	assert_eq((mat.next_pass as ShaderMaterial).get_shader_parameter("palette_index"), 2)
