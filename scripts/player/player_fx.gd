class_name PlayerFx
extends Node2D
## サブ武器と魔法の、すぐ消える見た目（ばくはつ・むち・火・ハンマー・いなずま・くさり）。
## PlayerFx.make() がその場で作る。当たり判定は無い（見た目だけ）。

var kind := "boom"
var life := 0.25
var size := 20.0
var color := Color(1.0, 0.6, 0.2)
var to := Vector2.ZERO       ## くさり・むちの先（この場所から見た位置）
var follow: Node2D           ## これに付いて動く（くさり）
var follow_offset := Vector2.ZERO
var anchor := Vector2.ZERO   ## くさりの先（世界の中の位置）

var _t := 0.0
var _life0 := 0.25


static func make(parent: Node, pos: Vector2, kind_: String, opts := {}) -> PlayerFx:
	var f := PlayerFx.new()
	f.kind = kind_
	for k in opts:
		f.set(k, opts[k])
	f._life0 = f.life
	f.z_index = 5
	parent.add_child(f)
	f.global_position = pos
	return f


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	if is_instance_valid(follow):
		global_position = follow.global_position + follow_offset
		to = anchor - global_position
	queue_redraw()


func _draw() -> void:
	var k := _t / _life0          # 0 → 1
	var a := 1.0 - k
	match kind:
		"boom":
			draw_circle(Vector2.ZERO, size * (0.4 + k * 0.6), Color(color.r, color.g, color.b, 0.45 * a))
			draw_arc(Vector2.ZERO, size * (0.5 + k * 0.5), 0.0, TAU, 20, Color(1, 1, 0.85, a), 2.0)
			draw_circle(Vector2.ZERO, size * 0.35 * a, Color(1, 1, 0.9, a))
		"whip":
			var pts := PackedVector2Array()
			for i in 9:
				var u := i / 8.0
				pts.append(to * u * minf(1.0, k * 3.0) + Vector2(0, sin(u * PI) * -7.0 * a))
			draw_polyline(pts, Color(0.5, 0.33, 0.2, a + 0.3), 2.0)
			draw_circle(pts[8], 2.0, Color(0.9, 0.8, 0.6, a))
		"flame":
			for i in 5:
				var u := (i + 0.5) / 5.0
				var p := to * u + Vector2(0, sin(_t * 30.0 + i) * 3.0 - k * 6.0)
				draw_circle(p, size * 0.3 * (1.0 - u * 0.4) * (0.6 + a * 0.4), Color(1.0, 0.45 + u * 0.3, 0.1, 0.75 * a))
				draw_circle(p, size * 0.15 * a, Color(1.0, 0.95, 0.6, a))
		"smash":
			draw_arc(Vector2.ZERO, size * (0.3 + k * 0.7), PI, TAU, 16, Color(1.0, 0.95, 0.8, a), 3.0)
			for i in 5:
				var x := (i - 2) * size * 0.4
				draw_line(Vector2(x, 0), Vector2(x * 1.3, -size * 0.5 * k), Color(0.8, 0.75, 0.65, a), 1.5)
		"bolt":
			var x := 0.0
			var y := -150.0
			var prev := Vector2(0, y)
			while y < 0.0:
				y += 15.0
				x = 0.0 if y >= 0.0 else sin(y * 12.9 + floorf(_t * 30.0)) * 7.0
				var p := Vector2(x, minf(y, 0.0))
				draw_line(prev, p, Color(0.75, 0.85, 1.0, a), 3.0)
				draw_line(prev, p, Color(1, 1, 1, a), 1.0)
				prev = p
		"chain":
			draw_line(Vector2.ZERO, to, Color(0.6, 0.62, 0.7), 1.5)
			var n := int(to.length() / 6.0)
			for i in n:
				draw_circle(to * (i / float(maxi(n, 1))), 1.0, Color(0.85, 0.87, 0.95))
			draw_colored_polygon([to + Vector2(-3, -3), to + Vector2(3, 0), to + Vector2(-3, 3)], Color(0.9, 0.9, 1.0))
		"mirror":
			draw_arc(Vector2.ZERO, size, -1.1, 1.1, 12, Color(0.8, 0.95, 1.0, 0.5 + 0.5 * sin(_t * 30.0)), 3.0)
		"sparkle":
			for i in 6:
				var ang := i * TAU / 6.0 + _t * 3.0
				draw_circle(Vector2(cos(ang), sin(ang)) * size * (0.4 + k * 0.6) + Vector2(0, -k * 10.0), 1.5, Color(color.r, color.g, color.b, a))
