shader_type canvas_item;
// 主人公用のシェーダー。
// 1) 装備に合わせて、絵の決まった色を別の色に置きかえる（src の色 → dst の色）
// 2) 攻撃が当たったときに一瞬だけ光らせる（flash）
// src と dst は scripts/core/game.gd の look_colors() が作る。
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform int swap_count = 0;
uniform vec3 src[32];
uniform vec3 dst[32];

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	for (int i = 0; i < swap_count; i++) {
		vec3 d = abs(c.rgb - src[i]);
		if (d.r + d.g + d.b < 0.003) {
			c.rgb = dst[i];
			break;
		}
	}
	c.rgb = mix(c.rgb, flash_color.rgb, flash);
	COLOR = c * COLOR;
}
