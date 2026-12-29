class_name InkBlob
extends Node2D
## 大ダコの墨。弧をえがいて飛び、床に落ちると黒い水たまりになる。水たまりの中では足がおそくなる

const POOL := 30.0

var damage := 9.0
var velocity := Vector2.ZERO
var life := 6.0
var _t := 0.0
var _pool := -1.0


static func make(parent: Node, pos: Vector2, speed: Vector2, damage_: float, life_ := 6.0) -> InkBlob:
	var b := InkBlob.new()
	b.damage = damage_
	b.velocity = speed
	b.life = life_
	b.z_index = 2
	parent.add_child(b)
	b.global_position = pos
	b.add_to_group("ink_blobs")
	return b


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	var p := get_tree().get_first_node_in_group("player") as Player
	if _pool >= 0.0:
		_pool += delta
		if _pool > life:
			queue_free()
		elif p != null and p.is_on_floor() and _pool < life - 0.5:
			var gap := p.global_position - global_position
			if absf(gap.x) < POOL and absf(gap.y) < 8.0 and absf(p.velocity.x) < 160.0:
				p.velocity.x *= 0.72
		return
	velocity.y += 520.0 * delta
	var step := velocity * delta
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + step + step.normalized() * 3.0, 1))
	if not hit.is_empty():
		if (hit.normal as Vector2).y > -0.5:
			queue_free()
			return
		global_position = hit.position
		_pool = 0.0
		Game.sfx("land", -8.0)
		return
	global_position += step
	if p != null and damage > 0.0:
		var to := global_position - p.global_position
		if absf(to.x) < 14.0 and to.y > -40.0 and to.y < 4.0:
			if p.take_hit(damage, global_position.x, 60.0, false):
				damage = 0.0
	if _t > 4.0:
		queue_free()


func _draw() -> void:
	if _pool < 0.0:
		var b := -velocity.normalized()
		for i in 5:
			draw_circle(b * i * 5.0, 6.5 - i * 1.1, Color(0.05, 0.02, 0.09))
		draw_circle(Vector2(-1.5, -2), 1.6, Color(0.45, 0.35, 0.6))
		return
	var k := clampf(_pool / 0.12, 0.2, 1.0) * clampf((life - _pool) / 0.6, 0.0, 1.0)
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1, 0.17))
	draw_circle(Vector2.ZERO, POOL * k, Color(0.04, 0.015, 0.08, 0.92))
	draw_circle(Vector2(-6, -5), POOL * 0.55 * k, Color(0.2, 0.12, 0.32, 0.6))
	draw_set_transform(Vector2.ZERO)
	for i in 3:
		var v := fmod(_pool * 0.8 + i * 0.33, 1.0)
		draw_circle(Vector2(sin(i * 2.7) * 18.0, -v * 6.0), 2.4 * (1.0 - v) * k, Color(0.16, 0.09, 0.26))
