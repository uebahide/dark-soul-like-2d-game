class_name FacePearl
extends AnimatableBody2D
## 大貝がはき出す、人の顔の真珠。床をはねながら転がってくる。
## 斬ると打ち返せる。打ち返した真珠が貝に当たると、貝は気をうしなう

static var TEX: Texture2D = HdTex.of(preload("res://assets/sprites/face_pearl.png"))
const R := 7.0

var damage := 14.0
var velocity := Vector2.ZERO
var owner_enemy: Enemy = null
var returned := false
var _t := 0.0
var _look := Sprite2D.new()


static func make(from: Enemy, pos: Vector2, speed: Vector2, damage_: float) -> FacePearl:
	var b := FacePearl.new()
	b.damage = damage_
	b.velocity = speed
	b.owner_enemy = from
	b.sync_to_physics = false
	b.collision_layer = 4
	b.collision_mask = 0
	b.z_index = 3
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(26, 34)      # 斬りやすいように、見た目より大きい
	shape.shape = box
	shape.position.y = -6.0
	b.add_child(shape)
	b._look.texture = TEX
	b.add_child(b._look)
	from.get_parent().add_child(b)
	b.global_position = pos
	b.add_to_group("face_pearls")
	return b


func _physics_process(delta: float) -> void:
	_t += delta
	velocity.y += (120.0 if returned else 520.0) * delta
	_look.rotation += velocity.x / R * 0.45 * delta
	var step := velocity * delta
	var space := get_world_2d().direct_space_state
	var side := space.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(step.x + signf(step.x) * R, 0), 1))
	if not side.is_empty() or _t > 3.2:
		_break()
		return
	var down := space.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, maxf(step.y, 0.0) + R), 1))
	global_position.x += step.x
	if not down.is_empty() and velocity.y > 0.0:
		global_position.y = (down.position as Vector2).y - R
		if velocity.y > 60.0:
			Game.sfx("land", -10.0)
		velocity.y = -minf(velocity.y * 0.72, 190.0)
	else:
		global_position.y += step.y
	if returned:
		if is_instance_valid(owner_enemy) and owner_enemy.state != Enemy.State.DEAD:
			var gap := global_position - owner_enemy.global_position
			if absf(gap.x) < 30.0 and gap.y > -70.0 and gap.y < 10.0:
				if owner_enemy.has_method("pearl_back"):
					owner_enemy.call("pearl_back", global_position.x)
				_break()
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		var to := global_position - p.global_position
		if absf(to.x) < 9.0 + R and to.y > -36.0 and to.y < R:
			if p.take_hit(damage, global_position.x, 150.0, false):
				_break()


func take_hit(_damage: float, from_x: float, _poise := 1.0, _knock := 90.0) -> bool:
	if returned:
		return false
	returned = true
	_t = 0.0
	var dir := 1.0 if global_position.x >= from_x else -1.0
	velocity = Vector2(dir * 330.0, -40.0)
	set_deferred("collision_layer", 0)
	Game.sfx("clang", -3.0)
	return true


func _break() -> void:
	Game.sfx("clang", -10.0)
	set_physics_process(false)
	set_deferred("collision_layer", 0)
	var tw := create_tween()
	tw.tween_property(_look, "scale", Vector2(1.7, 0.4), 0.08)
	tw.parallel().tween_property(_look, "modulate:a", 0.0, 0.14)
	tw.tween_callback(queue_free)
