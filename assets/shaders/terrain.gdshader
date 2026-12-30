shader_type canvas_item;
// 地形の石を、リアルな大きな1枚絵で見せるシェーダー（ステージ担当）。
// マスごとの絵ではなく、世界の位置に合わせて石の絵を貼るので、同じ模様がならばない。
// たいまつの光が当たると、石のでこぼこが見える。奥へ行くほど暗くなる影は level.gd が作る（shade_tex）。
// mode：0＝地面と壁（Ground）、1＝奥の壁（BackWall）、2＝窓わくなどの絵（ピンク色の所だけ奥の壁になる）
uniform int mode = 0;
uniform sampler2D wall_tex : source_color, repeat_enable, filter_nearest;
uniform sampler2D rock_tex : source_color, repeat_enable, filter_nearest;
uniform sampler2D cap_tex : source_color, repeat_enable, filter_nearest;   // 床の上の面
uniform sampler2D shade_tex : repeat_disable, filter_linear;               // 赤＝地面の明るさ、緑＝奥の壁の明るさ
uniform vec4 shade_rect = vec4(0.0, 0.0, 1.0, 1.0);                        // 影の絵がおおう範囲（ドット）
uniform float bump = 3.0;                                                  // でこぼこの強さ
uniform vec3 rim = vec3(0.0);        // 窓わくの夕日色を、この光の色にかえる（0なら夕日のまま）
varying vec2 wp;
varying float relief;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float lum(sampler2D t, vec2 p) {
	return dot(texture(t, p / 512.0).rgb, vec3(0.33));
}

void fragment() {
	vec4 a = texture(TEXTURE, UV);
	vec2 p = floor(wp) + 0.5;
	vec2 s = texture(shade_tex, (wp - shade_rect.xy) / shade_rect.zw).rg;
	vec3 n = vec3(0.0, 0.0, 1.0);
	relief = 0.0;
	ivec2 cell = ivec2(floor(UV * 8.0));
	bool rock = mode == 0 && cell.x < 4 && cell.y < 4;
	bool wall = mode == 1 || (mode == 2 && a.a > 0.5 && a.r > 0.9 && a.b > 0.9 && a.g < 0.1);
	if (wall) {
		vec3 c = texture(wall_tex, p / 512.0).rgb;
		n = normalize(vec3((lum(wall_tex, p - vec2(1.0, 0.0)) - lum(wall_tex, p + vec2(1.0, 0.0))) * bump, (lum(wall_tex, p - vec2(0.0, 1.0)) - lum(wall_tex, p + vec2(0.0, 1.0))) * bump, 1.0));
		relief = 1.0;
		a = vec4(c * s.g, 1.0);
	} else if (rock) {
		int m = cell.x + cell.y * 4;                       // 1＝上、2＝右、4＝下、8＝左 につながっている
		vec2 q = floor(mod(wp, 16.0));
		vec3 c = texture(rock_tex, p / 512.0).rgb;
		n = normalize(vec3((lum(rock_tex, p - vec2(1.0, 0.0)) - lum(rock_tex, p + vec2(1.0, 0.0))) * bump, (lum(rock_tex, p - vec2(0.0, 1.0)) - lum(rock_tex, p + vec2(0.0, 1.0))) * bump, 1.0));
		if ((m & 4) == 0) c *= q.y > 13.0 ? 0.35 : (q.y > 10.0 ? 0.7 : 1.0);
		if ((m & 8) == 0) c *= q.x < 1.0 ? 0.3 : (q.x < 3.0 ? 1.45 : 1.0);
		if ((m & 2) == 0) c *= q.x > 14.0 ? 0.3 : (q.x > 12.0 ? 0.72 : 1.0);
		if ((m & 1) == 0) {
			vec4 k = texture(cap_tex, vec2(p.x / 512.0, (q.y + 0.5) / 16.0));
			c = mix(c, k.rgb, k.a);
			if (k.a > 0.9) n = vec3(0.0, q.y < 3.0 ? -0.7 : 0.0, 0.72);
		}
		relief = 1.0;
		a = vec4(c * s.r, 1.0);
	}
	if (mode == 2 && !wall && rim.g > 0.0 && a.a > 0.99 && a.r > a.b * 1.2) a.rgb = vec3(dot(a.rgb, vec3(0.4))) * rim;
	COLOR = a;
	NORMAL = n;
}

void light() {
	float k = 1.0;
	if (relief > 0.5) {
		vec3 d = normalize(vec3(normalize(LIGHT_DIRECTION.xy + vec2(0.0001)), 0.75));
		k = clamp(dot(NORMAL, d) * 1.55, 0.0, 1.7);
	}
	LIGHT = vec4(LIGHT_COLOR.rgb * LIGHT_ENERGY * COLOR.rgb * k, LIGHT_COLOR.a);
}
