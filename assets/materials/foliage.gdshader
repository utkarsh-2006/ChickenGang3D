shader_type spatial;
render_mode cull_disabled;
// Vertex-coloured plants that lean in the wind: the higher the vertex, the further it moves.
uniform float strength = 0.35;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float gust = sin(TIME * 1.7 + w.x * 0.45 + w.z * 0.3) * 0.6 + sin(TIME * 3.9 + w.x * 1.3) * 0.25 + 0.3;
	VERTEX.x += gust * strength * VERTEX.y * VERTEX.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
