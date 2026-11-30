shader_type spatial;
// The Echoes Beneath — inverted-hull outline (second pass of the toon material).
// Dark *coloured* (a deep shade of the object's own palette colour, never black).
// Width grows gently with camera distance so it stays readable, clamped.
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;

uniform sampler2D palette : source_color, filter_nearest;
uniform int palette_size = 12;
uniform int palette_index = 0;
uniform float width : hint_range(0.0, 0.1) = 0.032;        // metres at ~10 m
uniform float width_max : hint_range(0.0, 0.2) = 0.07;     // clamp
uniform vec3 ink : source_color = vec3(0.10, 0.07, 0.16);  // deep indigo-brown
uniform float ink_mix : hint_range(0.0, 1.0) = 0.5;
uniform float withered : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float dist = max(-view_pos.z, 0.001);
	float w = min(width * (0.6 + 0.04 * dist), width_max);
	// Grow along the normal in object space; scale-compensated so non-uniform scale stays sane.
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	VERTEX += NORMAL * (w / scale);
}

void fragment() {
	float u = palette_index >= 0 ? (float(palette_index) + 0.5) / float(palette_size) : UV.x;
	vec3 base = texture(palette, vec2(u, 0.5)).rgb;
	vec3 col = mix(base * 0.45, ink, ink_mix);
	ALBEDO = mix(col, vec3(0.32, 0.31, 0.33), withered * 0.6);
}
