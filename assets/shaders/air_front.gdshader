shader_type canvas_item;
// 光と空気（手前）：画面全体の仕上げ。明るい所の にじみ・色の調整・画面のすみを少し暗く。
// HUD より下の層にかける（HUD やメニューの字は変えない）。数字は scripts/core/air.gd が入れる。
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float bloom = 0.95;             // にじみの強さ
uniform float thresh = 0.68;            // これより明るい所が にじむ
uniform float sat = 1.12;               // 色のこさ
uniform float curve = 0.3;              // 明暗のめりはり
uniform vec3 cool : source_color = vec3(0.92, 0.96, 1.08);      // 暗い所にかける色
uniform vec3 warm : source_color = vec3(1.06, 1.0, 0.94);       // 明るい所にかける色
uniform float vig = 0.8;                // すみの暗さ
uniform float aspect = 1.7778;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(screen, uv).rgb;
	if (bloom > 0.0) {
		vec3 b = vec3(0.0);
		for (int i = 0; i < 10; i++) {
			float a = float(i) * 2.399;
			float r = (5.0 + float(i) * 3.2) / 1080.0;
			b += max(texture(screen, uv + vec2(cos(a) / aspect, sin(a)) * r).rgb - thresh, 0.0);
		}
		c += b / 10.0 * bloom;
	}
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = clamp(mix(vec3(l), c, sat), 0.0, 1.0);
	c = mix(c, c * c * (3.0 - 2.0 * c), curve);
	c *= mix(cool, warm, smoothstep(0.15, 0.7, l));
	vec2 v = uv - 0.5;
	c *= 1.0 - dot(v, v) * vig;
	COLOR = vec4(c, 1.0);
}
