shader_type canvas_item;
// 主人公用のシェーダー。
// 1) 装備に合わせて、絵の決まった色を別の色に置きかえる（src の色 → dst の色）
// 2) 攻撃が当たったときに一瞬だけ光らせる（flash）
// src と dst は scripts/core/game.gd の look_colors() が作る。
//
// メモ：fragment() に入ってきた COLOR には、もう絵の色がかけてある（絵の色 × modulate）。
// ほかのキャラ（flash.gdshader）と同じ濃さにするため、ここでも「色 × 色」で出している。
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform int swap_count = 0;
uniform vec3 src[64];
uniform vec3 dst[64];
// 3) 弓のねらい：腰から上だけを bend（ラジアン）だけ かたむける。pivot は コマの中の腰の場所（ドット）、cell は 1コマの大きさ
uniform float bend = 0.0;
uniform vec2 pivot = vec2(63.0, 68.0);
uniform vec2 shoulder = vec2(64.0, 54.0);    // 肩。腕と弓は ここでも回る
uniform float lean = 0.35;
uniform vec2 cell = vec2(128.0, 96.0);
uniform vec2 sheet = vec2(16.0, 21.0);       // 横と縦の コマ数
varying vec4 tone;

void vertex() {
	tone = COLOR;
}

mat2 turn(float a) {
	return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

bool is_arm(vec2 q) {
	return q.x > 4.0 && q.y < 16.0 && (q.x > 8.0 || (q.y > -5.0 && q.y < 8.0));
}

// コマの中の場所 q の、絵の中でのドット。コマの外は 左上のはし（いつも透明）
ivec2 dot_at(vec2 corner, vec2 q, vec2 size) {
	bool inside = q.x > 0.5 && q.y > 0.5 && q.x < cell.x - 0.5 && q.y < cell.y - 0.5;
	return ivec2((corner + (inside ? q / cell : vec2(0.002))) / sheet * size);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 c = tex.rgb;
	vec3 tint = COLOR.rgb;                       // 絵の色 × modulate
	float alpha = tex.a * COLOR.a;
	if (bend != 0.0) {
		vec2 at = UV * sheet;
		vec2 size = vec2(textureSize(TEXTURE, 0));
		vec2 corner = floor(at);
		vec2 q = (at - corner) * cell - pivot;
		// 腰より上は ぜんぶ、足は 動かさない。体から 横へはなれた所（弓の下のはし）も 一緒に回す
		float w = smoothstep(-3.0, 7.0, -q.y + max(0.0, abs(q.x) - 11.0) * 1.3);
		q = turn(-bend * lean * w) * q + pivot - shoulder;
		// 腕と弓（コマの中で 肩より前の所）は、さらに肩を中心に回して 体の上に重ねる
		vec2 arm = turn(-bend * (1.0 - lean)) * q;
		tex = is_arm(arm) ? texelFetch(TEXTURE, dot_at(corner, arm + shoulder, size), 0) : vec4(0.0);
		if (tex.a < 0.5 && (!is_arm(q) || (q.x < 8.0 && abs(q.y) < 6.0))) {
			vec4 body = texelFetch(TEXTURE, dot_at(corner, q + shoulder, size), 0);
			tex = body.a > tex.a ? body : tex;
		}
		c = tex.rgb;
		tint = tex.rgb * tone.rgb;
		alpha = tex.a * tex.a * tone.a;
	}
	for (int i = 0; i < swap_count; i++) {
		vec3 d = abs(tex.rgb - src[i]);
		if (d.r + d.g + d.b < 0.003) {
			c = dst[i];
			tint = tint / max(tex.rgb, vec3(0.004)) * dst[i];   // 絵の色のかわりに、新しい色をかける
			break;
		}
	}
	c = mix(c, flash_color.rgb, flash);
	COLOR = vec4(c * tint, alpha);
}
