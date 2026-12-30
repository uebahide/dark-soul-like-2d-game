class_name BloodThread
extends AnimatableBody2D
## 血糸の看護尼が 仲間につなぐ赤い糸。まん中あたりを斬ると切れる（切れると 看護尼が よろめく）

var nurse: BloodNurse = null
var ally: Enemy = null
var _t := 0.0
var _seg := SegmentShape2D.new()


static func make(nurse_: BloodNurse, ally_: Enemy) -> BloodThread:
	var b := BloodThread.new()
	b.nurse = nurse_
	b.ally = ally_
	b.sync_to_physics = false
	b.collision_layer = 4
	b.collision_mask = 0
	b.z_index = 4
	var s := CollisionShape2D.new()
	s.shape = b._seg
	b.add_child(s)
	nurse_.get_parent().add_child(b)
	b.add_to_group("blood_threads")
	return b


func good() -> bool:
	return is_instance_valid(nurse) and nurse._mode == "heal" and nurse.state == Enemy.State.SPECIAL and is_instance_valid(ally) and ally.state != Enemy.State.DEAD


func _ends() -> Array[Vector2]:
	return [nurse.global_position + Vector2(nurse.facing * 10.0, -37.0) * nurse._size, ally.global_position + Vector2(0, 0.0 if ally.flying else -22.0)]


func _physics_process(delta: float) -> void:
	_t += delta
	if not good():
		queue_free()
		return
	var e := _ends()
	global_position = e[0]
	var to := e[1] - e[0]
	_seg.a = to * 0.2 + Vector2(0, 6)
	_seg.b = to * 0.8 + Vector2(0, 6)
	queue_redraw()


func take_hit(_damage: float, from_x: float, _poise := 1.0, _knock := 90.0) -> bool:
	if not good():
		return false
	Game.sfx("swing", -2.0)
	nurse.thread_cut(from_x)
	queue_free()
	return true


func _draw() -> void:
	if not good():
		return
	var e := _ends()
	var to := e[1] - e[0]
	var grow := clampf(_t / 0.25, 0.0, 1.0)
	var pts := PackedVector2Array()
	for i in 19:
		var u := i / 18.0 * grow
		pts.append(to * u + Vector2(0, sin(u * PI) * 9.0 + sin(_t * 9.0 + i * 0.9) * 0.9))
	draw_polyline(pts, Color(0.4, 0.02, 0.08, 0.8), 3.0)
	draw_polyline(pts, Color(1.0, 0.16, 0.24), 1.4)
	for i in 3:                    # 血の玉が 仲間へ流れていく
		var u := fmod(_t * 0.9 + i / 3.0, 1.0) * grow
		draw_circle(to * u + Vector2(0, sin(u * PI) * 9.0), 2.0, Color(1.0, 0.55, 0.55))
	if grow >= 1.0:                # 仲間のまわりに のぼる 十字
		draw_circle(to, 15.0, Color(1.0, 0.2, 0.3, 0.13 + 0.06 * sin(_t * 8.0)))
		for i in 3:
			var k := fmod(_t * 0.8 + i * 0.37, 1.0)
			var q := to + Vector2((i - 1) * 9.0 + sin(k * 5.0 + i) * 2.0, 6.0 - k * 34.0)
			var c := Color(1.0, 0.45, 0.5, sin(k * PI))
			draw_rect(Rect2(q - Vector2(2.5, 0.5), Vector2(5, 1)), c)
			draw_rect(Rect2(q - Vector2(0.5, 2.5), Vector2(1, 5)), c)
