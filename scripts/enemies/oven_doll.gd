class_name OvenDoll
extends CharacterBody2D
## 大魔女のかまどから出てくる、焼けた わら人形。走ってきて とびつく。斬れば くずれて消える。こわれた所に少しだけ火がのこる

static var TEX: Texture2D = HdTex.of(preload("res://assets/sprites/oven_doll.png"))

var damage := 9.0
var life := 6.0
var _t := 0.0
var _end := -1.0
var _jumped := -1.0
var _sprite: Sprite2D


static func make(parent: Node, pos: Vector2, speed: Vector2, damage_: float) -> OvenDoll:
	var b := OvenDoll.new()
	b.damage = damage_
	b.collision_layer = 4
	b.collision_mask = 1
	b.z_index = 4
	b.velocity = speed
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(22, 30)
	shape.shape = box
	shape.position = Vector2(0, -15)
	b.add_child(shape)
	b._sprite = Sprite2D.new()
	b._sprite.texture = TEX
	b._sprite.hframes = 4
	b._sprite.position = Vector2(0, -21)
	b.add_child(b._sprite)
	parent.add_child(b)
	b.global_position = pos
	b.add_to_group("oven_dolls")
	return b


func _physics_process(delta: float) -> void:
	_t += delta
	if _end >= 0.0:
		_end += delta
		_sprite.scale = Vector2(1.0 + _end, maxf(0.05, 1.0 - _end * 3.0))
		_sprite.position.y = -21.0 * _sprite.scale.y
		if _end > 0.33:
			queue_free()
		return
	velocity.y = minf(velocity.y + 780.0 * delta, 420.0)
	var p := get_tree().get_first_node_in_group("player") as Player
	var to := p.global_position - global_position if p != null else Vector2(999, 0)
	if is_on_floor():
		if _jumped >= 0.0 and _t - _jumped > 0.2:
			_break()
			return
		if _jumped < 0.0 and _t > 0.35:
			if absf(to.x) < 58.0 and p.state != Player.State.DEAD:
				# かがんでから、とびつく
				velocity = Vector2(signf(to.x) * 165.0, -215.0)
				_jumped = _t
			else:
				velocity.x = move_toward(velocity.x, signf(to.x) * 92.0, 500.0 * delta)
		_sprite.flip_h = to.x < 0.0
	_sprite.frame = int(_t * 12.0) % 4
	move_and_slide()
	if _t > 0.3 and p != null and absf(to.x) < 17.0 and absf(to.y) < 34.0:
		if p.take_hit(damage, global_position.x, 60.0):
			_break()
			return
	if _t > life:
		_break()


func _break() -> void:
	if _end >= 0.0:
		return
	_end = 0.0
	set_deferred("collision_layer", 0)
	FirePatch.make(get_parent(), global_position, damage * 0.6, {"width": 13.0, "life": 1.1, "warn": 0.45})


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knock := 90.0) -> bool:
	if _end >= 0.0 or _t < 0.15:
		return false
	Game.sfx("hit", -6.0)
	_end = 0.0
	set_deferred("collision_layer", 0)
	return true
