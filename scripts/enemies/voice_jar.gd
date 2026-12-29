class_name VoiceJar
extends Node2D
## 百の喉の魔女が投げる、声をとじこめた びん。床でわれると、中の声が輪になって広がる（SoundRing）

var damage := 13.0
var velocity := Vector2.ZERO
var reach := 120.0
var _t := 0.0


static func make(parent: Node, pos: Vector2, speed: Vector2, damage_: float, reach_ := 120.0) -> VoiceJar:
	var j := VoiceJar.new()
	j.damage = damage_
	j.velocity = speed
	j.reach = reach_
	j.z_index = 3
	parent.add_child(j)
	j.global_position = pos
	j.add_to_group("voice_jars")
	return j


func _physics_process(delta: float) -> void:
	_t += delta
	velocity.y += 520.0 * delta
	rotation += signf(velocity.x) * 7.0 * delta
	var step := velocity * delta
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + step + step.normalized() * 5.0, 1))
	if not hit.is_empty() or _t > 4.0:
		SoundRing.make(get_parent(), global_position + Vector2(0, -8), damage, reach, 150.0).modulate = Color(0.6, 1.1, 1.6)
		queue_free()
		return
	global_position += step
	# とちゅうで 主人公に当たっても われる
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null and velocity.y > 0.0:
		var to := global_position - p.global_position
		if absf(to.x) < 13.0 and to.y > -38.0 and to.y < 4.0 and p.take_hit(damage, global_position.x - signf(velocity.x) * 10.0, 90.0, false):
			SoundRing.make(get_parent(), global_position, 0.0, reach * 0.6, 150.0).modulate = Color(0.6, 1.1, 1.6)
			queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 7.0, Color(0.04, 0.07, 0.1))
	draw_circle(Vector2.ZERO, 5.8, Color(0.25, 0.5, 0.55))
	draw_circle(Vector2(0, 1), 3.0, Color(0.8, 1.0, 0.95))
	draw_rect(Rect2(-2.6, -10.0, 5.2, 4.5), Color(0.5, 0.34, 0.16))
	draw_circle(Vector2(-2.2, -2.4), 1.2, Color.WHITE)
