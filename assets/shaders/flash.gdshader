shader_type canvas_item;
// 攻撃が当たったときに、絵を一瞬だけ白く光らせるシェーダー。
// flash を 0〜1 で動かす（スクリプトから設定する）。
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.rgb = mix(c.rgb, flash_color.rgb, flash);
	COLOR = c * COLOR;
}
