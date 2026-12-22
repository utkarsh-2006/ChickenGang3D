shader_type spatial;
// The Chickensoft mascot stores a colour MASK in its vertex colours
// (black = body, red = comb, green = beak + feet, blue = eyes), not real colours.
// This maps each mask channel to a friendly colour.
uniform vec3 body_color : source_color = vec3(1.0, 0.96, 0.86);
uniform vec3 comb_color : source_color = vec3(0.93, 0.16, 0.12);
uniform vec3 beak_color : source_color = vec3(1.0, 0.62, 0.1);
uniform vec3 eye_color : source_color = vec3(0.05, 0.05, 0.08);

void fragment() {
	vec3 m = clamp(COLOR.rgb, 0.0, 1.0);
	float rest = clamp(1.0 - (m.r + m.g + m.b), 0.0, 1.0);
	ALBEDO = body_color * rest + comb_color * m.r + beak_color * m.g + eye_color * m.b;
	ROUGHNESS = 0.8;
}
