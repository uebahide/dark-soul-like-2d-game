shader_type canvas_item;
render_mode blend_premul_alpha;     // 光は足し算、幕は黒でかくす（rgb＝足す光、a＝かくす強さ）
// ステージを移るときの「丸く閉じる・開く」幕（scripts/ui/stage_move.gd）。
// center を中心に、radius より外が黒。ふちは やわらかく、内がわに 残り火の色の細い輪が光る。
// glow を上げると、中心（門）から あたたかい光が ふくらむ。
uniform vec2 center = vec2(240.0, 135.0);     // 画面（480×270）の上の場所
uniform float radius = 400.0;
uniform float soft = 30.0;
uniform float glow = 0.0;
uniform vec4 glow_color : source_color = vec4(1.0, 0.86, 0.6, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.55, 0.2, 1.0);

void fragment() {
	vec2 p = UV * vec2(480.0, 270.0);
	float d = distance(p, center);
	float dark = smoothstep(radius - soft, radius, d);
	// ふちの輪：閉じかけ・開きかけの間だけ見える
	float show = smoothstep(380.0, 250.0, radius) * smoothstep(0.0, 14.0, radius);
	float rim = exp(-pow((d - (radius - soft * 0.75)) / 5.0, 2.0)) * 0.55 * show;
	float g = glow * exp(-d * d / (2.0 * 58.0 * 58.0));
	vec3 light = glow_color.rgb * g * 0.8 + rim_color.rgb * rim;
	COLOR = vec4(light * (1.0 - dark), dark);
}
