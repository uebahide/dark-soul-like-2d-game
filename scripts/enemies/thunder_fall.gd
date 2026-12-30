class_name ThunderFall
extends Node2D
## 空から落ちる雷（三つ火の魔導師）。床の光の輪が ちぢんで知らせてから落ちる。防御できない。輪の外に出てよける

var damage := 12.0
var warn := 0.6
var delay := 0.0
var width := 13.0
var tall := 150.0
var _t := 0.0
var _hit := false


static func make(parent: Node, pos: Vector2, damage_: float, opts := {}) -> ThunderFall:
	var b := ThunderFall.new()
	b.damage = damage_
	for k in opts:
		b.set(k, opts[k])
	b.z_index = 4
	parent.add_child(b)
	b.global_position = pos
	b.add_to_group("thunder_falls")
	return b


func _physics_process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		return
	if _t == 0.0:      # 天井があれば、そこから落ちる
		var up := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -6), global_position + Vector2(0, -190), 1))
		tall = 190.0 if up.is_empty() else global_position.y - up.position.y
	_t += delta
	queue_redraw()
	if _t >= warn and _t - delta < warn:
		Game.sfx("spell_thunder_hit", -8.0)
	if _t > warn + 0.32:
		queue_free()
		return
	if _hit or _t < warn or _t > warn + 0.14:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		var to := p.global_position - global_position
		if absf(to.x) < width + 3.0 and to.y < 12.0 and to.y > -tall:
			_hit = p.take_hit(damage, global_position.x, 110.0, true)


func _draw() -> void:
	if delay > 0.0:
		return
	var c := Color(1.0, 0.92, 0.5)
	if _t < warn:
		var k := _t / warn
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.22))
		draw_arc(Vector2.ZERO, width, 0.0, TAU, 28, Color(c, 0.9), 2.0)
		draw_arc(Vector2.ZERO, width * (2.6 - 1.6 * k), 0.0, TAU, 28, Color(c, 0.6 * k), 2.0)
		draw_circle(Vector2.ZERO, width * k, Color(c, 0.35))
		draw_set_transform(Vector2.ZERO)
		draw_line(Vector2.ZERO, Vector2(0, -tall), Color(c, 0.12 + 0.18 * k), 1.0)
		return
	var f := 1.0 - (_t - warn) / 0.32
	draw_rect(Rect2(-width * f, -tall, width * 2.0 * f, tall), Color(0.75, 0.65, 1.0, 0.22 * f))
	for j in 2:
		var pts := PackedVector2Array()
		var n := int(tall / 12.0) + 2
		var s := int(_t * 30.0) * 7.3 + j * 3.1 + global_position.x
		for i in n:
			pts.append(Vector2(0.0 if i == n - 1 else (fposmod(sin(s * 12.99 + i * 78.23) * 437.58, 1.0) - 0.5) * 15.0, -tall * (1.0 - float(i) / (n - 1))))
		draw_polyline(pts, Color(0.62, 0.5, 1.0, f), 5.0 - j * 2.0)
		draw_polyline(pts, Color(1.0, 0.98, 0.8, f), 2.0 - j)
	draw_circle(Vector2(0, -2), 9.0 * f, Color(1.0, 0.97, 0.75, 0.8 * f))
