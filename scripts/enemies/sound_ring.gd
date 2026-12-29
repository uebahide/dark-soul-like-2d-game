class_name SoundRing
extends Node2D
## 鐘の音の輪（鐘の司教が鳴らす）。音のように まわりへ広がる。輪が来るときに 盾で受けるか、ころがって くぐりぬける

const THICK := 9.0

var damage := 13.0
var speed := 200.0
var reach := 260.0
var _r := 16.0
var _hit := false


static func make(parent: Node, pos: Vector2, damage_: float, reach_ := 260.0, speed_ := 200.0) -> SoundRing:
	var s := SoundRing.new()
	s.damage = damage_
	s.reach = reach_
	s.speed = speed_
	s.z_index = 4
	parent.add_child(s)
	s.global_position = pos
	s.add_to_group("sound_rings")
	Game.sfx("clang", 1.0)
	return s


func _physics_process(delta: float) -> void:
	_r += speed * delta
	queue_redraw()
	if _r > reach:
		queue_free()
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null and not _hit and damage > 0.0:
		var d := (p.global_position + Vector2(0, -16)).distance_to(global_position)
		if absf(d - _r) < THICK:
			_hit = p.take_hit(damage, global_position.x, 130.0)


func _draw() -> void:
	var a := clampf((reach - _r) / 60.0, 0.0, 1.0)
	draw_arc(Vector2.ZERO, _r, 0.0, TAU, 72, Color(1.0, 0.82, 0.42, 0.9 * a), 3.5)
	draw_arc(Vector2.ZERO, _r - 6.0, 0.0, TAU, 64, Color(1.0, 0.7, 0.3, 0.35 * a), 5.0)
	draw_arc(Vector2.ZERO, _r + 3.0, 0.0, TAU, 72, Color(1.0, 0.97, 0.8, 0.8 * a), 1.0)
