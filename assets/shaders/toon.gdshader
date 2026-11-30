shader_type spatial;
// The Echoes Beneath — toon shader (Compatibility renderer).
// 3 hard bands (shade / mid / lit) + thin rim, cool tinted shadows (never black),
// palette-strip albedo, receives the directional shadow, `withered` drains colour.
render_mode diffuse_lambert;

uniform sampler2D palette : source_color, filter_nearest;
uniform int palette_size = 12;
// >= 0: whole surface uses this palette entry. -1: use UV.x across the strip (models).
uniform int palette_index = 0;

uniform vec3 shadow_tint : source_color = vec3(0.30, 0.32, 0.82); // blue-violet
uniform float shade_level : hint_range(0.0, 1.0) = 0.30;          // darkest band brightness
uniform float mid_level : hint_range(0.0, 1.0) = 0.62;            // middle band brightness
uniform float band_lit : hint_range(-1.0, 1.0) = 0.50;            // N·L above this = lit
uniform float band_mid : hint_range(-1.0, 1.0) = 0.10;            // N·L above this = mid
uniform float shadow_glaze : hint_range(0.0, 0.5) = 0.09;      // additive cool glaze in shade (yellow can't multiply into violet)
uniform float rim_strength : hint_range(0.0, 1.0) = 0.15;
uniform float rim_width : hint_range(0.0, 1.0) = 0.22;

// 0 = restored, 1 = fully withered (al-yabas).
uniform float withered : hint_range(0.0, 1.0) = 0.0;
uniform vec3 withered_tint : source_color = vec3(0.84, 0.82, 0.76); // bone-white (slightly warm to cancel the cool ambient)

vec3 palette_color(vec2 uv) {
	float u = palette_index >= 0 ? (float(palette_index) + 0.5) / float(palette_size) : uv.x;
	return texture(palette, vec2(u, 0.5)).rgb;
}

void fragment() {
	vec3 base = palette_color(UV);
	float luma = dot(base, vec3(0.299, 0.587, 0.114));
	vec3 drained = mix(vec3(luma * 0.85 + 0.1), withered_tint, 0.5);
	ALBEDO = mix(base, drained, withered);
}

void light() {
	float ndl = dot(NORMAL, LIGHT) * ATTENUATION; // shadow folds into the bands
	float band = ndl > band_lit ? 1.0 : (ndl > band_mid ? mid_level : shade_level);
	// Withered flattens the bands toward a dull middle.
	band = mix(band, 0.62, withered * 0.85);
	vec3 tint = mix(shadow_tint, vec3(1.0), band);
	DIFFUSE_LIGHT += LIGHT_COLOR * band * tint / PI;
	// Cool glaze in the shaded bands: added on top of albedo, so warm colours get violet shadows too.
	SPECULAR_LIGHT += shadow_tint * (1.0 - band) * shadow_glaze * (1.0 - withered);
	// Thin rim on the lit side only, gone when withered.
	float rim = step(1.0 - rim_width, 1.0 - max(dot(NORMAL, VIEW), 0.0)) * step(band_mid, ndl);
	DIFFUSE_LIGHT += LIGHT_COLOR * rim * rim_strength * (1.0 - withered) / PI;
}
