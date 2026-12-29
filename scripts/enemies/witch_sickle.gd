class_name WitchSickle
extends Node2D
## 魔女が投げる鎌：回りながら飛んでいき、もどってくる（行きと帰りで1回ずつ当たる。盾で ふせげる）

var witch: Enemy = null
var dir := 1
var far := 170.0
var damage := 14.0
var _t := 0.0
var _from := Vector2.ZERO
var _hit := [false, false]


static func make(witch_: Enemy, pos: Vector2, dir_: int, far_: float, damage_: float) -> WitchSickle:
	var s := WitchSickle.new()
	s.witch = witch_
	s.dir = dir_
	s.far = far_
	s.damage = damage_
	s.z_index = 5
	s._from = pos
	witch_.get_parent().add_child(s)
	s.global_position = pos
	return s


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	# 行きは だんだんおそく、帰りは だんだんはやく
	var k := _t / 0.62
	if k >= 2.0:
		queue_free()
		return
	global_position = _from + Vector2(dir * far * (1.0 - (1.0 - k) * (1.0 - k)), 14.0 * sin(k * PI * 0.5) - (0.0 if k < 1.0 else 6.0 * (k - 1.0)))
	if fmod(_t, 0.2) < delta:
		Game.sfx("swing", -18.0)
	var back := 1 if k > 1.0 else 0
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or _hit[back]:
		return
	var to := p.global_position + Vector2(0, -17) - global_position
	if absf(to.x) < 15.0 and absf(to.y) < 25.0:
		_hit[back] = true
		p.take_hit(damage, global_position.x - (dir if back == 0 else -dir) * 20.0, 90.0)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, _t * 22.0 * dir)
	var o := PackedVector2Array()
	var q := PackedVector2Array()
	for i in 9:
		var a := -0.6 + i * 0.42
		o.append(Vector2(cos(a), sin(a)) * 12.5)
		q.append(Vector2(cos(a), sin(a)) * 11.0)
	for i in range(8, -1, -1):
		var a := -0.6 + i * 0.42
		var w := 4.8 * sin(PI * (i + 0.6) / 9.6)
		o.append(Vector2(cos(a), sin(a)) * (10.8 - w - 1.4))
		q.append(Vector2(cos(a), sin(a)) * (10.8 - w))
	draw_line(Vector2(10, -6), Vector2(-4, -13), Color(0.09, 0.06, 0.05), 5.0)
	draw_line(Vector2(10, -6), Vector2(-3, -12.5), Color(0.44, 0.3, 0.2), 3.0)
	draw_colored_polygon(o, Color(0.07, 0.06, 0.09))
	draw_colored_polygon(q, Color(0.68, 0.71, 0.8))
	draw_set_transform(Vector2.ZERO)
