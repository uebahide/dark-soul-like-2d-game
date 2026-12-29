class_name HarpString
extends Node2D
## 百の喉の魔女の「音の糸」。細い糸がはられ（warn 秒）、鳴ったしゅんかんに切りさく。糸の上から はなれてよける。盾では受けられない

var damage := 16.0
var warn := 0.8
var a := Vector2.ZERO
var b := Vector2.ZERO
var _t := 0.0
var _hit := false


static func make(parent: Node, from: Vector2, to: Vector2, damage_: float, warn_ := 0.8) -> HarpString:
	var s := HarpString.new()
	s.damage = damage_
	s.warn = warn_
	s.a = from
	s.b = to
	s.z_index = 4
	parent.add_child(s)
	s.global_position = Vector2.ZERO
	s.add_to_group("harp_strings")
	return s


func _physics_process(delta: float) -> void:
	var before := _t < warn
	_t += delta
	queue_redraw()
	if _t < warn:
		return
	if before:
		Game.sfx("clang", -12.0)
	if not _hit and _t < warn + 0.12:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null:
			# 主人公の体（足もと・腰・胸）の どこかが糸の近くにあるか
			for h: float in [-6.0, -16.0, -26.0]:
				var at := p.global_position + Vector2(0, h)
				if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < 9.0:
					_hit = p.take_hit(damage, p.global_position.x - p.facing * -10.0, 90.0, true)
					break
	if _t > warn + 0.35:
		queue_free()


func _draw() -> void:
	if _t < warn:
		var k := _t / warn
		var c := Color(1.0, 0.45 + 0.3 * k, 0.55, 0.25 + 0.6 * k)
		var n := 14
		var side := (b - a).normalized().orthogonal()
		var line := PackedVector2Array()
		for i in n + 1:
			var u := float(i) / n
			line.append(a.lerp(b, u) + side * sin(u * PI * 3.0 + _t * 40.0) * 1.6 * k)
		draw_polyline(line, c, 1.0 + k)
		return
	var f := 1.0 - (_t - warn) / 0.35
	draw_line(a, b, Color(0.45, 1.0, 0.9, 0.5 * f), 13.0 * f)
	draw_line(a, b, Color(0.95, 1.0, 1.0, f), 4.0 * f)
