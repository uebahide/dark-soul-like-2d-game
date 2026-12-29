class_name IceLance
extends Node2D
## 投げられた氷の槍（氷串の兵・最初の王）。盾で受けられる。床や壁に当たると、ささって くだける

const SHAPE: PackedVector2Array = [Vector2(24, 0), Vector2(6, -2.6), Vector2(-24, -1.4), Vector2(-22, 0), Vector2(-24, 1.4), Vector2(6, 2.6)]

var damage := 16.0
var velocity := Vector2.ZERO
var weight := 60.0
var _t := 0.0
var _stuck := 0.0


static func make(parent: Node, pos: Vector2, speed: Vector2, damage_: float) -> IceLance:
	var l := IceLance.new()
	l.damage = damage_
	l.velocity = speed
	l.rotation = speed.angle()
	l.z_index = 3
	parent.add_child(l)
	l.global_position = pos
	l.add_to_group("ice_lances")
	return l


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _stuck > 0.0:
		_stuck -= delta
		modulate.a = clampf(_stuck / 0.3, 0.0, 1.0)
		if _stuck <= 0.0:
			queue_free()
		return
	velocity.y += weight * delta
	rotation = velocity.angle()
	var next := global_position + velocity * delta
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		var tip := next + velocity.normalized() * 14.0
		var to := tip - p.global_position
		if absf(to.x) < 13.0 and to.y > -40.0 and to.y < 2.0:
			if p.take_hit(damage, global_position.x, 130.0, false):
				Game.sfx("clang", -12.0)
				queue_free()
				return
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, next + velocity.normalized() * 18.0, 1))
	global_position = next
	if not hit.is_empty():
		_stuck = 0.9
		Game.sfx("clang", -14.0)
	elif _t > 2.5:
		queue_free()


func _draw() -> void:
	var edge := PackedVector2Array()
	for q in SHAPE:
		edge.append(q * Vector2(1.06, 1.7))
	draw_colored_polygon(edge, Color(0.05, 0.12, 0.25))
	draw_colored_polygon(SHAPE, Color(0.55, 0.8, 0.95))
	draw_line(Vector2(-20, -0.6), Vector2(20, -0.4), Color(0.95, 1.0, 1.0), 1.0)
	if _stuck <= 0.0:
		draw_line(Vector2(-26, 0), Vector2(-58, 0), Color(0.7, 0.9, 1.0, 0.35), 2.0)
