class_name Zap
extends Node2D
## いなずま（ねむり首の海月）。はじめ細い光の線で場所を知らせ、少しあとに走る。防げないので、線からはなれる
## b_node を入れると、線のはしが その敵についていく（2匹のあいだに走る いなずま）

var damage := 12.0
var from := Vector2.ZERO
var to := Vector2.ZERO
var a_node: Node2D = null
var b_node: Node2D = null
var warn := 0.7
var life := 0.28
var width := 9.0
var _t := 0.0
var _hit := false
var _linked := false


static func make(parent: Node, a: Vector2, b: Vector2, damage_: float, opts := {}) -> Zap:
	var z := Zap.new()
	z.from = a
	z.to = b
	z.damage = damage_
	for k: String in opts:
		z.set(k, opts[k])
	z._linked = z.b_node != null
	z.z_index = 3
	parent.add_child(z)
	z.global_position = Vector2.ZERO
	z.add_to_group("zaps")
	return z


func _gone(n: Node2D) -> bool:
	return n == null or not is_instance_valid(n) or (n as Enemy).state == Enemy.State.DEAD


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _linked:
		if _gone(a_node) or _gone(b_node):
			queue_free()
			return
		from = a_node.global_position
		to = b_node.global_position
	if _t >= warn and _t - delta < warn:
		Game.sfx("magic", -6.0)
	if _t >= warn and _t < warn + life and not _hit:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null:
			for y: float in [-4.0, -20.0, -36.0]:
				var q := p.global_position + Vector2(0, y)
				if Geometry2D.get_closest_point_to_segment(q, from, to).distance_to(q) < width + 6.0:
					if p.take_hit(damage, from.x, 90.0, true):
						_hit = true
					break
	if _t > warn + life:
		queue_free()


func _bolt(rough: float, seed_: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out := PackedVector2Array([from])
	var n := maxi(3, int(from.distance_to(to) / 12.0))
	var side := (to - from).normalized().orthogonal()
	for i in range(1, n):
		out.append(from.lerp(to, float(i) / n) + side * rng.randf_range(-rough, rough))
	out.append(to)
	return out


func _draw() -> void:
	if _t < warn:
		var k := _t / warn
		draw_line(from, to, Color(1.0, 0.35, 0.35, 0.25 + 0.4 * k), 1.0)
		if int(_t * 24.0) % 2 == 0:
			draw_polyline(_bolt(3.0 + 2.0 * k, int(_t * 24.0)), Color(0.8, 0.95, 1.0, 0.2 + 0.4 * k), 1.0)
		return
	var s := int(_t * 40.0)
	draw_polyline(_bolt(6.0, s), Color(0.35, 0.55, 1.0, 0.55), 7.0)
	draw_polyline(_bolt(5.0, s), Color(0.7, 0.92, 1.0), 3.0)
	draw_polyline(_bolt(5.0, s), Color.WHITE, 1.0)
	draw_circle(to, 5.0 + (s % 3) * 2.0, Color(0.8, 0.95, 1.0, 0.7))
