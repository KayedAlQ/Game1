shader_type spatial;
// The Echoes Beneath — toon shader (Compatibility renderer).
// KEY light (directional sun): 3 hard bands (shade / mid / lit) + thin rim + additive cool
//   glaze in shade; shadow folds into the bands via ATTENUATION.
// FILL lights (omni/spot lanterns): soft 2-band fill, multiplied by ATTENUATION so it fades
//   to exactly zero at the light's range; no floor, rim or glaze (M02 review #1–#2).
// palette-strip albedo; `withered` drains colour and flattens the bands.
render_mode diffuse_lambert;

uniform sampler2D palette : source_color, filter_nearest;
uniform int palette_size = 12;
// >= 0: whole surface uses this palette entry. -1: use UV.x across the strip (models).
uniform int palette_index = 0;

uniform vec3 shadow_tint : source_color = vec3(0.30, 0.32, 0.82); // blue-violet
uniform float shade_level : hint_range(0.0, 1.0) = 0.30;          // darkest key band
uniform float mid_level : hint_range(0.0, 1.0) = 0.62;            // middle key band
uniform float band_lit : hint_range(-1.0, 1.0) = 0.50;            // N·L above this = lit
uniform float band_mid : hint_range(-1.0, 1.0) = 0.10;            // N·L above this = mid
uniform float shadow_glaze : hint_range(0.0, 0.5) = 0.09;         // additive cool glaze in shade
uniform float rim_strength : hint_range(0.0, 1.0) = 0.15;
uniform float rim_width : hint_range(0.0, 1.0) = 0.22;
uniform float fill_strength : hint_range(0.0, 2.0) = 0.8;         // local (lantern) lights

// 0 = restored, 1 = fully withered (al-yabas).
uniform float withered : hint_range(0.0, 1.0) = 0.0;
uniform vec3 withered_tint : source_color = vec3(0.50, 0.47, 0.52); // ash with a bruised-violet cast
uniform float withered_keep_hue : hint_range(0.0, 1.0) = 0.25;    // share of original colour that survives

vec3 palette_color(vec2 uv) {
	float u = palette_index >= 0 ? (float(palette_index) + 0.5) / float(palette_size) : uv.x;
	return texture(palette, vec2(u, 0.5)).rgb;
}

void fragment() {
	vec3 base = palette_color(UV);
	float luma = dot(base, vec3(0.299, 0.587, 0.114));
	// Withered: darker ash, some sickly hue survives, contrast kept (not a washed-out grey).
	vec3 ash = mix(vec3(luma * 0.62), withered_tint * (0.55 + luma * 0.6), 0.45);
	vec3 drained = mix(ash, base * 0.7, withered_keep_hue);
	ALBEDO = mix(base, drained, withered);
}

void light() {
	float ndl_raw = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float ndl = ndl_raw * ATTENUATION; // shadow folds into the bands
		float band = ndl > band_lit ? 1.0 : (ndl > band_mid ? mid_level : shade_level);
		// Withered deepens the shadows instead of flattening: gaunt, hollow shapes.
		band = mix(band, band * band * 0.95, withered);
		vec3 tint = mix(shadow_tint, vec3(1.0), band);
		DIFFUSE_LIGHT += LIGHT_COLOR * band * tint / PI;
		// Cool glaze in shade, weighted by this light's brightness (zero-energy light adds nothing).
		float key = clamp(dot(LIGHT_COLOR / PI, vec3(0.299, 0.587, 0.114)), 0.0, 1.0);
		SPECULAR_LIGHT += shadow_tint * (1.0 - band) * shadow_glaze * key * (1.0 - withered * 0.5);
		float rim = step(1.0 - rim_width, 1.0 - max(dot(NORMAL, VIEW), 0.0)) * step(band_mid, ndl);
		DIFFUSE_LIGHT += LIGHT_COLOR * rim * rim_strength * (1.0 - withered) / PI;
	} else {
		float band = ndl_raw > band_lit ? 1.0 : (ndl_raw > band_mid ? 0.5 : 0.0);
		DIFFUSE_LIGHT += LIGHT_COLOR * band * ATTENUATION * fill_strength * (1.0 - withered * 0.5) / PI;
	}
}
