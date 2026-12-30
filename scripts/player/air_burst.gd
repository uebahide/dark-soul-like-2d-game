class_name AirBurst
extends Node2D
## 二段ジャンプの演出：足もとの空気が輪になって広がる。見た目だけで、当たり判定は無い。
## player.gd の二段ジャンプが、主人公の足の位置に1つ置く。0.4秒ほどで自分から消える。

const LIFE := 0.42
const C_AIR := Color(0.86, 0.94, 1.0)

var _t := 0.0


func _ready() -> void:
	z_index = 6


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / LIFE, 0.0, 1.0)
	var out := 1.0 - pow(1.0 - k, 3.0)             # はじめは速く、あとは ゆっくり広がる
	# 下へ けった空気のすじ
	for i in 5:
		var x := (i - 2) * 5.0
		var top := 2.0 + out * 10.0 + absf(x) * 0.3
		draw_rect(Rect2(x, top, 1, lerpf(9.0, 2.0, k)), Color(C_AIR, 0.7 * (1.0 - k)))
	# 横に つぶれた輪（ななめ上から見た形）が2つ、少しずれて広がる
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.3))
	if k < 0.3:
		draw_circle(Vector2.ZERO, 6.0 + out * 16.0, Color(1, 1, 1, 0.3 * (1.0 - k / 0.3)))
	draw_arc(Vector2.ZERO, 5.0 + out * 27.0, 0.0, TAU, 32, Color(C_AIR, 0.9 * (1.0 - k)), lerpf(7.0, 2.0, k))
	var k2 := clampf((_t - 0.08) / (LIFE - 0.08), 0.0, 1.0)
	if _t > 0.08:
		var out2 := 1.0 - pow(1.0 - k2, 3.0)
		draw_arc(Vector2.ZERO, 3.0 + out2 * 17.0, 0.0, TAU, 28, Color(1, 1, 1, 0.6 * (1.0 - k2)), lerpf(5.0, 1.5, k2))
	draw_set_transform(Vector2.ZERO)
	# 左右へ流れる小さな空気のかたまり
	for side in [-1.0, 1.0]:
		for j in 3:
			var d := (8.0 + j * 6.0) + out * (16.0 + j * 5.0)
			var y := 2.0 - j * 1.5 - out * (2.0 + j)
			var r := lerpf(2.6 - j * 0.5, 0.6, k)
			draw_circle(Vector2(side * d, y), r, Color(C_AIR, 0.55 * (1.0 - k)))
