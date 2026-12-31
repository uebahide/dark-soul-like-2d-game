shader_type canvas_item;
// 地形の石を、リアルな大きな1枚絵で見せるシェーダー（ステージ担当）。
// マスごとの絵ではなく、世界の位置に合わせて石の絵を貼るので、同じ模様がならばない。
// たいまつの光が当たると、石のでこぼこが見える。奥へ行くほど暗くなる影は level.gd が作る（shade_tex）。
// mode：0＝地面と壁（Ground）、1＝奥の壁（BackWall）、2＝窓わくなどの絵（ピンク色の所だけ奥の壁になる）、3＝坂（UV.y が、坂の表面からの深さ）、4＝崖の岩、5＝くずれた石積み
uniform int mode = 0;
uniform float dens = 1.0;       // 絵の細かさ（2なら、1ドットを縦横2つに分けた絵）
uniform sampler2D wall_tex : source_color, repeat_enable, filter_nearest;
uniform sampler2D rock_tex : source_color, repeat_enable, filter_nearest;
uniform sampler2D cap_tex : source_color, repeat_enable, filter_nearest;   // 床の上の面
uniform sampler2D shade_tex : repeat_disable, filter_linear;               // 赤＝地面の明るさ、緑＝奥の壁の明るさ
uniform vec4 shade_rect = vec4(0.0, 0.0, 1.0, 1.0);                        // 影の絵がおおう範囲（ドット）
uniform float bump = 3.0;                                                  // でこぼこの強さ
uniform vec3 rim = vec3(0.0);        // 窓わくの夕日色を、この光の色にかえる（0なら夕日のまま）
uniform float crag = 0.0;            // 1なら、かべを ごつごつした崖にする（土や岩のステージ）
uniform vec2 rock_size = vec2(16.0, 14.0);      // 崖の岩1つの大きさ（深さ、ふちにそった長さ）
uniform float grey = 0.6;                       // 岩の色を灰色に寄せる度合い
varying vec2 wp;
varying float relief;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float lum(sampler2D t, vec2 p) {
	return dot(texture(t, p / 512.0).rgb, vec3(0.33));
}

float hash2(vec2 v) {
	return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec4 a = texture(TEXTURE, UV);
	vec2 p = (floor(wp * dens) + 0.5) / dens;
	float px1 = 1.0 / dens;
	vec2 s = texture(shade_tex, (wp - shade_rect.xy) / shade_rect.zw).rg;
	vec3 n = vec3(0.0, 0.0, 1.0);
	relief = 0.0;
	ivec2 cell = ivec2(floor(UV * 8.0));
	bool rock = mode == 0 && cell.x < 4 && cell.y < 4;
	if (mode == 3) rock = false;
	bool wall = mode == 1 || (mode == 2 && a.a > 0.5 && a.r > 0.9 && a.b > 0.9 && a.g < 0.1);
	if (wall) {
		vec3 c = texture(wall_tex, p / 512.0).rgb;
		n = normalize(vec3((lum(wall_tex, p - vec2(px1, 0.0)) - lum(wall_tex, p + vec2(px1, 0.0))) * bump, (lum(wall_tex, p - vec2(0.0, px1)) - lum(wall_tex, p + vec2(0.0, px1))) * bump, 1.0));
		relief = 1.0;
		a = vec4(c * s.g, 1.0);
	} else if (rock) {
		int m = cell.x + cell.y * 4;                       // 1＝上、2＝右、4＝下、8＝左 につながっている
		vec2 q = floor(mod(wp, 16.0) * dens) / dens;
		vec3 c = texture(rock_tex, p / 512.0).rgb;
		n = normalize(vec3((lum(rock_tex, p - vec2(px1, 0.0)) - lum(rock_tex, p + vec2(px1, 0.0))) * bump, (lum(rock_tex, p - vec2(0.0, px1)) - lum(rock_tex, p + vec2(0.0, px1))) * bump, 1.0));
		float drop = 0.0;                                  // 崖の上のかどを丸くする（草が下へたれる）
		float cut = 1.0;
		if (crag > 0.5) {
			float side = min((m & 8) == 0 ? q.x : 99.0, (m & 2) == 0 ? 15.0 - q.x : 99.0);
			if ((m & 1) == 0 && side < 7.0) drop = floor((7.0 - side) * (7.0 - side) * 0.13);
			if (crag > 1.5) drop = 0.0;                     // 石の建物：かどは mode 5 の石でくずす
			if (q.y < drop) cut = 0.0;
			c *= side < 1.0 ? 0.6 : 1.0;
			if ((m & 4) == 0) c *= q.y > 13.0 ? 0.5 : 1.0;
		} else {
			if ((m & 4) == 0) c *= q.y > 13.0 ? 0.35 : (q.y > 10.0 ? 0.7 : 1.0);
			if ((m & 8) == 0) c *= q.x < 1.0 ? 0.3 : (q.x < 3.0 ? 1.45 : 1.0);
			if ((m & 2) == 0) c *= q.x > 14.0 ? 0.3 : (q.x > 12.0 ? 0.72 : 1.0);
		}
		if ((m & 1) == 0) {
			vec4 k = texture(cap_tex, vec2(p.x / 512.0, (q.y - drop + 0.5 * px1) / 16.0));
			c = mix(c, k.rgb, k.a);
			if (k.a > 0.9) n = vec3(0.0, q.y - drop < 3.0 ? -0.7 : 0.0, 0.72);
		}
		relief = 1.0;
		a = vec4(c * s.r, cut);
	} else if (mode == 3) {
		vec3 c = texture(rock_tex, p / 512.0).rgb;
		n = normalize(vec3((lum(rock_tex, p - vec2(px1, 0.0)) - lum(rock_tex, p + vec2(px1, 0.0))) * bump, (lum(rock_tex, p - vec2(0.0, px1)) - lum(rock_tex, p + vec2(0.0, px1))) * bump, 1.0));
		float d = floor(UV.y * 512.0 * dens) / dens;
		if (d < 16.0) {
			vec4 k = texture(cap_tex, vec2(p.x / 512.0, (d + 0.5 * px1) / 16.0));
			c = mix(c, k.rgb, k.a);
			if (k.a > 0.9) n = vec3(0.0, d < 3.0 ? -0.7 : 0.0, 0.72);
		}
		relief = 1.0;
		a = vec4(c * s.r, 1.0);
	} else if (mode == 4) {
		// 崖の岩：ふちにそって、大きさのちがう岩がつみ重なる。いちばん近い岩を選び、丸みと すき間の影をつける
		vec2 e = (floor(UV * 512.0 * dens) + 0.5) / dens;                  // x＝深さ（9がもとの かべの線）、y＝ふちにそった位置
		bool under = e.y > 8000.0;
		vec2 g = e / rock_size + vec2(0.0, under ? 0.0 : floor(wp.x / 64.0) * 0.37);
		float best = 9.0;
		float second = 9.0;
		vec2 who = vec2(0.0);
		vec2 to = vec2(0.0);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 id = floor(g) + vec2(float(i), float(j));
				vec2 at = id + 0.5 + (vec2(hash2(id), hash2(id + 31.7)) - 0.5) * 0.8;
				vec2 r = (g - at) * mix(0.8, 1.25, hash2(id + 9.1));
				float l = max(length(r), max(abs(r.x), abs(r.y)) * 1.18);      // 少し角ばった岩
				if (l < best) { second = best; best = l; who = id; to = r; } else if (l < second) second = l;
			}
		}
		float depth = (who.x + 0.5 + (hash2(who) - 0.5) * 0.8) * rock_size.x;       // その岩の まん中の深さ
		float gap = second - best;
		float show = 1.0;
		if (depth < 6.0 || (depth < 14.0 && best > 0.62)) show = 0.0;               // 外がわは、岩の形のままに でこぼこ
		if (depth > 19.0 + 9.0 * hash2(who + 3.3) || (depth > 16.0 && gap < 0.1)) show = 0.0;       // 中は、土の中に うもれていく
		vec3 c = texture(rock_tex, (p * 0.9 + who * 37.0) / 512.0).rgb;
		c = mix(c, vec3(dot(c, vec3(0.38))), grey) * (0.95 + 0.6 * hash2(who + 17.0)) + 0.03 * grey;
		vec2 up = under ? vec2(to.x, to.y * 0.4) : vec2(-to.y, to.x);               // x＝上むきの度合い
		c *= clamp(1.05 + up.x * 0.9 - best * 0.35, 0.45, 1.55);
		c *= gap < 0.07 ? 0.35 : (gap < 0.16 ? 0.7 : 1.0);
		if (depth < 14.0 && best > 0.54) c *= 0.5;                                  // 輪かく
		float sx = under ? to.y : to.x;
		n = normalize(vec3(sx * 0.9, -up.x * 0.9, 0.8));
		relief = 1.0;
		a = vec4(c * mix(1.0, s.r, 0.7), show);
	}
	if (mode == 5) {
		// くずれた石積み：段ごとに長さのちがう石が、少しずつ出たり ひっこんだりする
		vec2 e = (floor(UV * 512.0 * dens) + 0.5) / dens;                  // x＝深さ（9がもとの かべの線）、y＝ふちにそった位置
		bool under = e.y > 8000.0;
		float wall_id = under ? floor(wp.y / 48.0) : floor(wp.x / 48.0);
		float size = under ? 21.0 : 11.0;                  // 天井は、横に長い石
		float course = floor(e.y / size + 0.3 * hash2(vec2(wall_id, 3.0)));
		float q = fract(e.y / size + 0.3 * hash2(vec2(wall_id, 3.0))) * size;
		float h1 = hash2(vec2(course, wall_id));
		float h2 = hash2(vec2(course + 40.0, wall_id));
		float front = h1 < 0.35 ? 9.0 - floor(h2 * 3.0) : 9.0 - floor(h2 * 7.0);          // 石の おもて
		float back = front + 12.0 + floor(hash2(vec2(course + 80.0, wall_id)) * 13.0);
		if (under) {
			front = 9.0 - (h1 < 0.4 ? 0.0 : floor(h2 * 5.0));
			back = front + 10.0 + floor(h1 * 5.0);
		}     // 石のおく
		vec3 c = texture(rock_tex, (p + vec2(h1, h2) * 300.0) / 512.0).rgb;
		c = mix(c, vec3(dot(c, vec3(0.34))), 0.25) * (0.95 + 0.5 * h2) + 0.015;
		float edge = min(e.x - front, back - e.x);
		float corner = min(edge, min(q, size - q));
		float show = edge > 0.0 ? 1.0 : 0.0;
		if (e.x - front < 1.5 && (q < 1.5 || q > size - 1.5)) show = 0.0;                        // かどは欠けている
		if (under) c *= e.x - front < 2.0 ? 0.45 : 0.62;                                   // 天井は下をむくので暗い
		else if (q < 2.0) c *= 1.3;
		else if (q > 8.5) c *= 0.6;
		if (corner < 1.0) c *= 0.4;
		n = normalize(vec3(0.0, under ? 0.5 : (q < 2.5 ? -0.6 : (q > 8.5 ? 0.5 : 0.0)), 0.8));
		relief = 1.0;
		a = vec4(c * mix(1.0, s.r, 0.7), show);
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
