class_name SwampBrood
extends CharacterBody2D
## 沼の子ども：小さな追っ手。剣でも魔法でも1回斬れば消える
##   toad  … 背卵のひきがえるの背中から出る、人の顔の子ガエル。ぴょんぴょん とんでくる
##   larva … 首巣のはちが はき出す幼虫。地面をはってくる

static var TOAD: Texture2D = HdTex.of(preload("res://assets/sprites/toadling.png"))

var kind := "toad"
var damage := 8.0
var life := 6.0
var _t := 0.0
var _wait := 0.2
var _end := -1.0
var _sprite: Sprite2D


static func make(parent: Node, pos: Vector2, speed: Vector2, kind_: String, damage_: float) -> SwampBrood:
	var b := SwampBrood.new()
	b.kind = kind_
	b.damage = damage_
	b.velocity = speed
	b.collision_layer = 4
	b.collision_mask = 1
	b.z_index = 4
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(18, 16)
	shape.shape = box
	shape.position = Vector2(0, -8)
	b.add_child(shape)
	if kind_ == "toad":
		b._sprite = Sprite2D.new()
		b._sprite.texture = TOAD
		b._sprite.position = Vector2(0, -10)
		b.add_child(b._sprite)
	parent.add_child(b)
	b.global_position = pos
	b.add_to_group("swamp_brood")
	return b


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _end >= 0.0:
		_end += delta
		if _end > 0.3:
			queue_free()
		return
	velocity.y = minf(velocity.y + 780.0 * delta, 420.0)
	var p := get_tree().get_first_node_in_group("player") as Player
	var to := p.global_position - global_position if p != null else Vector2.ZERO
	if is_on_floor():
		if kind == "toad":
			velocity.x = 0.0
			_wait -= delta
			if _wait <= 0.0:
				_wait = randf_range(0.2, 0.4)
				velocity = Vector2(signf(to.x) * randf_range(105.0, 150.0), -randf_range(170.0, 230.0))
		else:
			velocity.x = signf(to.x) * 46.0 * (0.4 + absf(sin(_t * 7.0)))
	if _sprite != null:
		_sprite.flip_h = velocity.x < 0.0 if velocity.x != 0.0 else to.x < 0.0
		_sprite.scale = Vector2(1.0, 1.0) if is_on_floor() else Vector2(0.88, 1.14)
	move_and_slide()
	if p != null and _t > 0.3 and absf(to.x) < 13.0 and to.y > -10.0 and to.y < 34.0 and p.take_hit(damage, global_position.x, 80.0, false):
		_pop()
	elif _t > life:
		_pop()


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knock := 90.0) -> bool:
	if _end >= 0.0:
		return false
	Game.sfx("hit", -8.0)
	_pop()
	return true


func _pop() -> void:
	_end = 0.0
	set_deferred("collision_layer", 0)
	if _sprite != null:
		_sprite.visible = false


func _draw() -> void:
	if _end >= 0.0:
		var k := _end / 0.3
		var c := Color(0.62, 0.72, 0.3) if kind == "toad" else Color(0.9, 0.86, 0.7)
		for i in 7:
			draw_circle(Vector2(0, -8) + Vector2.from_angle(i * TAU / 7.0) * (4.0 + 18.0 * k), 2.6 * (1.0 - k), Color(c, 1.0 - k))
	elif kind == "larva":
		var f := signf(velocity.x) if velocity.x != 0.0 else 1.0
		for i in 5:
			var q := Vector2((i - 2) * 3.6 * f, -4.0 - 2.4 * absf(sin(_t * 7.0 + i * 0.9)))
			draw_circle(q, 3.9 - absf(i - 2) * 0.3, Color(0.16, 0.1, 0.12))
		for i in 5:
			var q := Vector2((i - 2) * 3.6 * f, -4.0 - 2.4 * absf(sin(_t * 7.0 + i * 0.9)))
			draw_circle(q, 3.0 - absf(i - 2) * 0.3, Color(0.82, 0.76, 0.6).lightened(0.12 * (i % 2)))
			if i == 4:
				draw_circle(q + Vector2(1.4 * f, 0), 1.3, Color(0.25, 0.05, 0.1))
