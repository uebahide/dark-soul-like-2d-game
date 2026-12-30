shader_type canvas_item;
// 何かを手に入れたときの演出（scripts/ui/get_show.gd）：まわりを暗くして、主人公のまわりだけ明るく残す。
uniform vec2 center = vec2(0.5, 0.6);   // 明るく残す所（画面の左上が 0,0・右下が 1,1）
uniform float amount = 0.0;             // 0〜1 で 暗さ

void fragment() {
	vec2 d = (UV - center) * vec2(480.0 / 270.0, 1.0);
	float far = smoothstep(0.12, 0.62, length(d));
	COLOR = vec4(0.02, 0.015, 0.045, amount * (0.18 + 0.62 * far));
}
