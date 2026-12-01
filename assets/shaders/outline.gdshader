shader_type spatial;
// The Echoes Beneath — inverted-hull outline. Applied to a SEPARATE child MeshInstance3D with
// shadow casting off (see ToonMaterial.apply), never as a next_pass.
// Dark *coloured* (a deep shade of the object's own palette colour, never black).
// Extruded in VIEW space along the correctly transformed normal (handles non-uniform and
// zero scale); width grows gently with distance, clamped.
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;

uniform sampler2D palette : source_color, filter_nearest;
uniform int palette_size = 12;
uniform int palette_index = 0;
uniform float width : hint_range(0.0, 0.5) = 0.032;        // metres at ~10 m
uniform float width_max : hint_range(0.0, 0.5) = 0.07;     // clamp
uniform vec3 ink : source_color = vec3(0.10, 0.07, 0.16);  // deep indigo-brown
uniform float ink_mix : hint_range(0.0, 1.0) = 0.5;
uniform float withered : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = MODELVIEW_NORMAL_MATRIX * NORMAL;
	float len = length(n);
	n = len > 1e-6 ? n / len : vec3(0.0);
	float dist = max(-view_pos.z, 0.001);
	float w = min(width * (0.6 + 0.04 * dist), width_max);
	view_pos.xyz += n * w;
	POSITION = PROJECTION_MATRIX * view_pos;
}

void fragment() {
	float u = palette_index >= 0 ? (float(palette_index) + 0.5) / float(palette_size) : UV.x;
	vec3 base = texture(palette, vec2(u, 0.5)).rgb;
	vec3 col = mix(base * 0.45, ink, ink_mix);
	ALBEDO = mix(col, vec3(0.08, 0.06, 0.09), withered * 0.6); // withered outlines go near-charcoal
}
