shader_type canvas_item;
render_mode unshaded, blend_add;
// 光と空気（奥）：遠景と地面のあいだに置く光。日のすじ・日のまわりの光・地平のもや。
// 地面や主人公より奥に描くので、人や敵の形は はっきり見えたまま。数字は scripts/core/air.gd が入れる。
uniform vec2 sun = vec2(0.5, 0.5);      // 画面の中の、日の位置（0〜1）
uniform float ray = 0.0;                // 日のすじの強さ
uniform float haze = 0.0;               // 日のまわりの ぼんやりした光
uniform vec3 ray_col : source_color = vec3(1.0, 0.78, 0.52);
uniform float fog = 0.0;                // もやの強さ
uniform vec3 fog_col : source_color = vec3(0.80, 0.66, 0.62);
uniform float fog_y = 0.57;             // もやの帯の高さ（画面の 0〜1）
uniform float fog_h = 0.07;             // もやの帯の太さ
uniform float aspect = 1.7778;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * vnoise(p); p *= 2.03; a *= 0.5; } return v; }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = vec3(0.0);
	if (ray > 0.0 || haze > 0.0) {
		vec2 d = (uv - sun) * vec2(aspect, 1.0);
		float dist = length(d);
		float rays = smoothstep(0.40, 0.80, fbm(vec2(atan(d.y, d.x) * 5.0, TIME * 0.03)));
		c += ray_col * (rays * exp(-dist * 2.3) * ray + exp(-dist * 4.5) * haze);
	}
	if (fog > 0.0) {
		float band = exp(-pow((uv.y - fog_y) / fog_h, 2.0));
		c += fog_col * fbm(vec2(uv.x * 5.0 + TIME * 0.02, uv.y * 14.0)) * band * fog;
	}
	COLOR = vec4(c, 1.0);
}
