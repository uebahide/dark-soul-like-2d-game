class_name TideWave
extends Node2D
## 百の喉の魔女が呼ぶ、低い波。床を走ってくるので とびこえる。盾では受けられない

const HIGH := 26.0

var damage := 16.0
var speed := 190.0
var dir := 1
var end_x := 0.0
var _t := 0.0
var _hit := false


static func make(parent: Node, floor_pos: Vector2, dir_: int, end: float, damage_: float, speed_ := 190.0) -> TideWave:
	var w := TideWave.new()
	w.damage = damage_
	w.dir = dir_
	w.end_x = end
	w.speed = speed_
	w.z_index = 3
	parent.add_child(w)
	w.global_position = floor_pos
	w.add_to_group("tide_waves")
	return w


func _physics_process(delta: float) -> void:
	_t += delta
	global_position.x += dir * speed * delta * clampf(_t / 0.4, 0.15, 1.0)
	queue_redraw()
	if (global_position.x - end_x) * dir > 0.0:
		queue_free()
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null and not _hit:
		var to := p.global_position - global_position
		if absf(to.x) < 15.0 and to.y > -HIGH + 5.0 and to.y < 12.0:
			_hit = p.take_hit(damage, global_position.x - dir * 10.0, 180.0, true)


func _draw() -> void:
	var k := minf(1.0, _t / 0.35) * clampf(absf(end_x - global_position.x) / 24.0, 0.0, 1.0)
	var h := HIGH * k * (1.0 + 0.08 * sin(_t * 14.0))
	var d := float(dir)
	draw_colored_polygon(PackedVector2Array([Vector2(-d * 58, 0), Vector2(-d * 34, -h * 0.35), Vector2(-d * 14, -h * 0.85), Vector2(d * 4, -h * 1.1), Vector2(d * 17, -h * 0.95), Vector2(d * 12, -h * 0.55), Vector2(d * 13, 0)]) if k > 0.05 else PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2(0, 1)]), Color(0.1, 0.3, 0.42, 0.88))
	if k <= 0.05:
		return
	draw_polyline(PackedVector2Array([Vector2(-d * 34, -h * 0.35), Vector2(-d * 14, -h * 0.85), Vector2(d * 4, -h * 1.1), Vector2(d * 17, -h * 0.95)]), Color(0.8, 1.0, 1.0, 0.95), 3.0)
	for i in 7:
		draw_circle(Vector2(d * (18.0 - i * 6.0), -h * (0.95 - 0.08 * i) + sin(_t * 18.0 + i * 1.9) * 2.5), 2.6 - i * 0.2, Color(0.9, 1.0, 1.0, 0.9))
