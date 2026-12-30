shader_type canvas_item;
render_mode unshaded;
// 真っ暗な場所（scripts/world/dark_zone.gd）。黒い幕に、明かりの数だけ 丸い穴をあける
uniform vec4 zone;                 // 暗い場所の 左・上・右・下（ステージの中の位置）
uniform vec4 fade = vec4(40.0);    // それぞれの はしの、ぼかしの長さ
uniform float inside = 0.0;        // 主人公が中にいるほど1。中にいる間は、外も暗く見える
uniform vec4 lights[16];           // 明かり：x・y・半径・強さ（0〜1）
uniform int count = 0;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(at) + 0.5;      // ドットにそろえる
	float d = smoothstep(zone.x, zone.x + fade.x, p.x) * smoothstep(zone.z, zone.z - fade.z, p.x)
			* smoothstep(zone.y, zone.y + fade.y, p.y) * smoothstep(zone.w, zone.w - fade.w, p.y);
	d = max(d, inside * 0.94);
	float glow = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i >= count) {
			break;
		}
		vec4 l = lights[i];
		float k = l.w * (1.0 - smoothstep(0.3, 1.0, length((p - l.xy) * vec2(1.0, 1.08)) / l.z));
		d *= 1.0 - k;
		glow += k * (1.0 - k);
	}
	vec3 c = vec3(0.006, 0.006, 0.016) + vec3(0.30, 0.12, 0.03) * min(glow, 0.3);      // 明かりの ふちは、あたたかい色
	COLOR = vec4(c, d * 0.985);
}
