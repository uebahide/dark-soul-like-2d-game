class_name SlashLine
extends Node2D
## 居合の線：まず細い線が光り（よける場所を教える）、warn 秒後に そこを斬る。線から はなれるか、斬る瞬間に ころがって よける

var to := Vector2.ZERO      ## 線の終わり（自分から見て）
var damage := 20.0
var warn := 0.5
var red := true
var width := 15.0
var _t := 0.0
var _done := false


static func make(parent: Node, from: Vector2, to_: Vector2, damage_: float, warn_ := 0.5, red_ := true) -> SlashLine:
	var s := SlashLine.new()
	s.damage = damage_
	s.warn = warn_
	s.red = red_
	s.z_index = 6
	parent.add_child(s)
	s.global_position = from
	s.to = to_ - from
	s.add_to_group("slash_lines")
	return s


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if not _done and _t >= warn:
		_done = true
		Game.sfx("swing_heavy", 0.0)
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null and p.state != Player.State.DEAD:
			for h: float in [-8.0, -18.0, -28.0]:
				var q := p.global_position + Vector2(0, h) - global_position
				if q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2.ZERO, to)) < width * 0.6:
					p.take_hit(damage, global_position.x + to.x * 0.5 - signf(to.x) * 4.0, 150.0, red)
					break
	if _t > warn + 0.32:
		queue_free()


func _draw() -> void:
	var c := Color(1.0, 0.35, 0.35) if red else Color(0.6, 0.9, 1.0)
	if _t < warn:
		var k := _t / warn
		draw_line(Vector2.ZERO, to * minf(1.0, k * 3.0), Color(c, 0.25 + 0.55 * k), 1.0 + k)
		return
	var u := (_t - warn) / 0.32
	var n := to.normalized().orthogonal()
	var w := width * 0.55 * (1.0 - u) * (1.0 - u)
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, to * 0.5 + n * (w + 0.6), to, to * 0.5 - n * (w + 0.6)]), Color(c.lightened(0.3), 0.8 * (1.0 - u)))
	draw_colored_polygon(PackedVector2Array([to * 0.04, to * 0.5 + n * (w * 0.45 + 0.4), to * 0.96, to * 0.5 - n * (w * 0.45 + 0.4)]), Color(1, 1, 1, 1.0 - u * 0.8))
