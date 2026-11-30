class_name ToonMaterial
extends RefCounted
## Builds and controls toon materials (toon pass + optional outline next_pass).

const TOON_SHADER_PATH: String = "res://assets/shaders/toon.gdshader"
const OUTLINE_SHADER_PATH: String = "res://assets/shaders/outline.gdshader"

static var _toon_shader: Shader = preload(TOON_SHADER_PATH)
static var _outline_shader: Shader = preload(OUTLINE_SHADER_PATH)


## A toon material using palette entry `palette_index` (clamped). `outline` adds the hull pass.
static func make(palette: Texture2D, palette_index: int, outline: bool) -> ShaderMaterial:
	var size: int = palette.get_width()
	var idx: int = clampi(palette_index, 0, size - 1)
	var mat := ShaderMaterial.new()
	mat.shader = _toon_shader
	mat.set_shader_parameter("palette", palette)
	mat.set_shader_parameter("palette_size", size)
	mat.set_shader_parameter("palette_index", idx)
	set_outline(mat, outline)
	return mat


## Adds or removes the outline pass, matching the toon pass's palette entry and withered value.
static func set_outline(mat: ShaderMaterial, enabled: bool) -> void:
	if not enabled:
		mat.next_pass = null
		return
	var outline := ShaderMaterial.new()
	outline.shader = _outline_shader
	for p: String in ["palette", "palette_size", "palette_index", "withered"]:
		var v: Variant = mat.get_shader_parameter(p)
		if v != null:
			outline.set_shader_parameter(p, v)
	mat.next_pass = outline


## Sets `withered` (clamped 0–1) on the toon pass and its outline pass.
static func set_withered(mat: ShaderMaterial, value: float) -> void:
	var v: float = clampf(value, 0.0, 1.0)
	mat.set_shader_parameter("withered", v)
	if mat.next_pass is ShaderMaterial:
		(mat.next_pass as ShaderMaterial).set_shader_parameter("withered", v)
