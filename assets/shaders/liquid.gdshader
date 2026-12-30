shader_type canvas_item;
render_mode unshaded;
// 水・深い水・毒の水面（ステージ担当）。ゆれる水面の線、ゆらめく光のあみ、下ほど濃い色
uniform vec2 size = vec2(160.0, 40.0);
uniform vec4 shallow : source_color = vec4(0.30, 0.68, 0.74, 0.30);
uniform vec4 deep : source_color = vec4(0.05, 0.22, 0.40, 0.52);
uniform vec4 foam : source_color = vec4(0.85, 1.0, 1.0, 0.9);
uniform float bubbles = 0.0;               // 1＝毒の沼（あわが わく）
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = floor(UV * size);
	float wave = floor(sin(p.x * 0.11 + TIME * 1.7) * 0.9 + sin(p.x * 0.27 - TIME * 1.2) * 0.7);
	float y = p.y - 1.0 - wave;
	float d = clamp(y / clamp(size.y, 24.0, 90.0), 0.0, 1.0);
	vec4 c = mix(shallow, deep, sqrt(d));
	float a = n(vec2(p.x * 0.09 + TIME * 0.35, p.y * 0.16 - TIME * 0.12));
	float b = n(vec2(p.x * 0.08 - TIME * 0.28, p.y * 0.14 + TIME * 0.16) + 7.0);
	float net = smoothstep(0.10, 0.0, abs(a - b)) * (1.0 - d) * (1.0 - bubbles * 0.6);
	c.rgb += foam.rgb * floor(net * 3.0) / 3.0 * 0.16;
	c.a = min(1.0, c.a + net * 0.06);
	if (bubbles > 0.5) {
		vec2 g = floor(vec2(p.x / 14.0, 0.0));
		float t = fract(TIME * 0.45 + h(g));
		vec2 q = vec2(mod(p.x, 14.0) - 3.0 - 8.0 * h(g + floor(TIME * 0.45 + h(g))), y - 12.0 * (1.0 - t));
		float r = 1.0 + 2.2 * t;
		if (dot(q, q) < r * r) { c = mix(c, foam, 0.55); }
	}
	c = mix(c, foam, step(0.0, y) * step(y, 1.0) * 0.85);
	COLOR = vec4(c.rgb, c.a * step(0.0, y));
}
