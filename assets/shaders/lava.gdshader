shader_type canvas_item;
render_mode unshaded;
// 溶岩（ステージ担当）。黒くかたまった皮のすき間から、とけた岩が光って ゆっくり流れる
uniform vec2 size = vec2(160.0, 40.0);     // 大きさ（ドット）
uniform bool falling = false;              // true＝滝（上から下へ流れ落ちる）
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = floor(UV * size);
	if (falling) {
		float e = abs(UV.x - 0.5) * 2.0 + (n(vec2(p.y * 0.07 - TIME * 2.4, 3.0)) - 0.5) * 0.35;   // ゆれる ふち
		vec2 fp = vec2(p.x * 0.16, p.y * 0.035 - TIME * 1.1);
		float v = n(fp + n(fp * 2.0) * 0.8) * 0.6 + n(fp * vec2(2.6, 2.2)) * 0.4;
		float t = floor(clamp(1.15 - e * 0.75 + (v - 0.5) * 1.5, 0.0, 1.0) * 8.0) / 8.0;
		vec3 k = mix(vec3(0.34, 0.07, 0.03), vec3(0.92, 0.32, 0.07), smoothstep(0.05, 0.5, t));
		COLOR = vec4(mix(k, vec3(1.0, 0.82, 0.40), smoothstep(0.55, 1.0, t)), step(e, 0.98));
	} else {
	float wave = sin(p.x * 0.09 + TIME * 1.3) * 1.2 + sin(p.x * 0.21 - TIME * 0.9) * 0.8;
	float y = p.y - 2.0 - wave;
	vec2 q = vec2(p.x * 0.055 + TIME * 0.12, p.y * 0.13);
	float a = n(q + n(q * 2.3 - TIME * 0.1) * 1.4) * 0.65 + n(q * 3.1 + TIME * 0.07) * 0.35;
	float hot = smoothstep(0.38, 0.62, 1.0 - abs(a - 0.5) * 2.4);
	hot = max(hot, 1.0 - smoothstep(0.0, 4.0, y));
	hot *= 1.0 - 0.45 * UV.y;
	hot = floor(hot * 7.0) / 7.0;
	vec3 c = mix(vec3(0.20, 0.05, 0.04), vec3(0.85, 0.24, 0.06), smoothstep(0.0, 0.5, hot));
	c = mix(c, vec3(1.0, 0.80, 0.36), smoothstep(0.5, 1.0, hot));
	COLOR = vec4(c, step(0.0, y));
	}
}
