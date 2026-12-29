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

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 c = tex.rgb;
	vec3 tint = COLOR.rgb;                       // 絵の色 × modulate
	for (int i = 0; i < swap_count; i++) {
		vec3 d = abs(tex.rgb - src[i]);
		if (d.r + d.g + d.b < 0.003) {
			c = dst[i];
			tint = COLOR.rgb / max(tex.rgb, vec3(0.004)) * dst[i];   // 絵の色のかわりに、新しい色をかける
			break;
		}
	}
	c = mix(c, flash_color.rgb, flash);
	COLOR = vec4(c * tint, tex.a * COLOR.a);
}
