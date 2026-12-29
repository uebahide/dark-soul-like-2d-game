class_name LostSoul
extends AnimatableBody2D
## 迷い灯の大口が はき出す、のみこまれた人の灯。ゆっくり追いかけてくる。剣でも魔法でも、斬れば消える

var damage := 11.0
var velocity := Vector2.ZERO
var color := Color(0.5, 0.9, 1.0)
var _t := 0.0
var _end := -1.0


static func make(parent: Node, pos: Vector2, speed: Vector2, damage_: float, color_ := Color(0.5, 0.9, 1.0)) -> LostSoul:
	var b := LostSoul.new()
	b.damage = damage_
	b.velocity = speed
	b.color = color_
	b.sync_to_physics = false
	b.collision_layer = 4
	b.collision_mask = 0
	b.z_index = 4
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(24, 28)      # 斬りやすいように、見た目より大きい
	shape.shape = box
	b.add_child(shape)
	parent.add_child(b)
	b.global_position = pos
	b.add_to_group("lost_souls")
	return b


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _end >= 0.0:
		_end += delta
		if _end > 0.3:
			queue_free()
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		var to := p.global_position + Vector2(0, -20) - global_position
		if _t > 0.45:
			velocity = velocity.move_toward(to.normalized() * 92.0, 190.0 * delta)
		if absf(to.x) < 13.0 and absf(to.y) < 24.0 and p.take_hit(damage, global_position.x, 90.0, false):
			_pop()
			return
	global_position += velocity * delta
	if _t > 5.0:
		_pop()


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knock := 90.0) -> bool:
	if _end >= 0.0:
		return false
	Game.sfx("magic", -10.0)
	_pop()
	return true


func _pop() -> void:
	_end = 0.0
	set_deferred("collision_layer", 0)


func _draw() -> void:
	if _end >= 0.0:
		var k := _end / 0.3
		for i in 8:
			draw_circle(Vector2.from_angle(i * TAU / 8.0) * (6.0 + 22.0 * k), 2.6 * (1.0 - k), Color(color, 1.0 - k))
		return
	for i in 5:
		draw_circle(-velocity * 0.05 * i + Vector2(sin(_t * 9.0 + i) * 2.0, 0), 8.0 - i * 1.4, Color(color, 0.32 - i * 0.05))
	draw_circle(Vector2.ZERO, 5.6, Color(color.lightened(0.55), 0.95))
	var dark := Color(0.03, 0.05, 0.12)
	draw_circle(Vector2(-2.0, -1.2), 1.2, dark)
	draw_circle(Vector2(2.0, -1.2), 1.2, dark)
	draw_circle(Vector2(0, 2.4), 1.1 + 0.5 * sin(_t * 8.0), dark)
