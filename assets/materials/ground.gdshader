shader_type spatial;
// Painted farm ground: patchy grass, and a dirt yard with paths leading out of it. One noise texture, no other maps.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 grass_a : source_color = vec3(0.45, 0.66, 0.24);
uniform vec3 grass_b : source_color = vec3(0.58, 0.75, 0.29);
uniform vec3 grass_c : source_color = vec3(0.36, 0.57, 0.22);
uniform vec3 dirt_a : source_color = vec3(0.77, 0.60, 0.40);
uniform vec3 dirt_b : source_color = vec3(0.66, 0.49, 0.32);
uniform vec2 yard = vec2(0.0, -3.8);
uniform float yard_radius = 4.5;
uniform vec4 paths[6];               // each: start x, start z, end x, end z
uniform float path_width = 0.85;
varying vec2 at;

float to_line(vec2 p, vec4 s) {
	vec2 d = s.zw - s.xy;
	return distance(p, s.xy + d * clamp(dot(p - s.xy, d) / dot(d, d), 0.0, 1.0));
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float big = texture(noise_tex, at * 0.021).r;
	float mid = texture(noise_tex, at * 0.083 + 0.37).r;
	float fine = texture(noise_tex, at * 0.31 + 0.71).r;
	float d = distance(at, yard) - yard_radius;
	for (int i = 0; i < 6; i++) {
		d = min(d, to_line(at, paths[i]) - path_width);
	}
	d += (mid - 0.5) * 0.9 + (fine - 0.5) * 0.5;
	vec3 grass = mix(grass_a, grass_b, smoothstep(0.42, 0.62, big));
	grass = mix(grass, grass_c, smoothstep(0.55, 0.66, mid) * 0.55);
	grass *= 0.94 + 0.12 * fine;
	vec3 dirt = mix(dirt_a, dirt_b, smoothstep(0.35, 0.8, mid) * 0.55);
	dirt *= 0.93 + 0.14 * fine;
	// worn, yellowed grass just outside the dirt, then a slightly darker lip where they meet
	grass = mix(grass, mix(grass_b, dirt_a, 0.45), smoothstep(0.9, 0.05, d) * 0.6);
	dirt = mix(dirt, dirt_b, smoothstep(-0.45, 0.0, d) * 0.6);
	ALBEDO = mix(dirt, grass, smoothstep(-0.05, 0.05, d));
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
