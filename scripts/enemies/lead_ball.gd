class_name LeadBall
extends Node2D
## 海ぞくの短筒の弾。まっすぐ速く飛ぶ。盾で受けられる

var damage := 14.0
var velocity := Vector2.ZERO
var size := 2.2
var _t := 0.0


static func make(parent: Node, pos: Vector2, speed: Vector2, damage_: float, size_ := 2.2) -> LeadBall:
	var b := LeadBall.new()
	b.damage = damage_
	b.velocity = speed
	b.size = size_
	b.z_index = 3
	parent.add_child(b)
	b.global_position = pos
	b.add_to_group("lead_balls")
	return b


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	var next := global_position + velocity * delta
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		var to := next - p.global_position
		if absf(to.x) < 9.0 + size and to.y > -42.0 - size and to.y < size:
			if p.take_hit(damage, global_position.x, 140.0, false):
				queue_free()
				return
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, next, 1))
	if not hit.is_empty() or _t > 1.6:
		Game.sfx("hit", -18.0)
		queue_free()
		return
	global_position = next


func _draw() -> void:
	var back := -velocity.normalized()
	draw_line(back * 4.0, back * minf(46.0, 420.0 * _t), Color(0.85, 0.9, 0.9, 0.35), size)
	draw_circle(Vector2.ZERO, size + 1.0, Color(0.08, 0.07, 0.1))
	draw_circle(Vector2.ZERO, size, Color(1.0, 0.75, 0.4))
