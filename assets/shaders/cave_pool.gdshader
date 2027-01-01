shader_type canvas_item;
// 洞くつの浅い水：上のふちが光り、ゆっくり ゆれる。足もとが すけて見える
void fragment() {
	float w = 0.06 * sin(UV.x * 2.1 + TIME * 0.9) + 0.04 * sin(UV.x * 5.3 - TIME * 1.3);
	float d = UV.y - 0.10 - w;
	float edge = smoothstep(0.0, 0.03, d) * (1.0 - smoothstep(0.04, 0.16, d));
	float glint = smoothstep(0.93, 1.0, sin(UV.x * 3.7 + UV.y * 9.0 + TIME * 0.7) * sin(UV.x * 1.3 - TIME * 0.35));
	vec3 c = mix(vec3(0.16, 0.46, 0.52), vec3(0.03, 0.10, 0.16), UV.y) + vec3(0.45, 0.85, 0.85) * (edge * 0.8 + glint * 0.25);
	COLOR = vec4(c, smoothstep(0.0, 0.02, d) * (0.45 + 0.35 * UV.y + edge * 0.3));
}
