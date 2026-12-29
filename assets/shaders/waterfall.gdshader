shader_type canvas_item;
render_mode unshaded;
// 流れおちる滝（ステージ担当）。同じ絵を2枚、ちがう速さで下へ流して重ねる
uniform float speed = 1.5;
uniform vec4 tint : source_color = vec4(0.75, 0.95, 1.0, 1.0);
uniform vec2 tiles = vec2(1.0, 4.0);      // 横・たてに何枚ぶんか
void fragment() {
	vec2 p = UV * tiles;
	float a = texture(TEXTURE, fract(vec2(p.x, p.y - TIME * speed))).g;
	float b = texture(TEXTURE, fract(vec2(p.x * 1.7 + 0.3, p.y * 0.6 - TIME * speed * 0.7))).g;
	float v = a * 0.6 + b * 0.5;
	float e = min(UV.x, 1.0 - UV.x) * tiles.x * 64.0;             // 左右のふちは、ほぐれる
	float al = smoothstep(0.0, 7.0, e - (1.0 - v) * 7.0) * (0.30 + v * 0.55);
	al *= smoothstep(0.0, 0.02, UV.y);
	COLOR = vec4(mix(vec3(0.16, 0.36, 0.42), vec3(0.86, 0.98, 1.0), smoothstep(0.45, 0.95, v)) * tint.rgb, al);
}
