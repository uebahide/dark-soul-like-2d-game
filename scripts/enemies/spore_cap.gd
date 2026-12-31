class_name SporeCap
extends CharacterBody2D
## 菌にのられた兵の頭から はずれた きのこ。走ってきて、はじける。その前に斬れば、しぼんで消える

static var TEX: Texture2D = HdTex.of(preload("res://assets/sprites/spore_cap.png"))

var damage := 14.0
var fuse := 2.6
var _t := 0.0
var _boom := false
var _end := -1.0
var _sprite: Sprite2D


static func make(parent: Node, pos: Vector2, damage_: float) -> SporeCap:
	var b := SporeCap.new()
	b.damage = damage_
	b.collision_layer = 4
	b.collision_mask = 1
	b.z_index = 4
	b.velocity = Vector2(0, -230)
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(26, 30)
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
	b.add_to_group("spore_caps")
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
	if _boom:
		# ふくらんで、はじける
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_sprite.scale = Vector2.ONE * (1.0 + 0.12 * sin(_t * 50.0) + 0.1)
	elif is_on_floor():
		velocity.x = move_toward(velocity.x, signf(to.x) * 98.0, 420.0 * delta)
		if is_on_wall():
			velocity.y = -190.0
		_sprite.flip_h = velocity.x < 0.0
	_sprite.frame = int(_t * 11.0) % 4
	move_and_slide()
	if not _boom and ((to.length() < 26.0 and _t > 0.7) or _t > fuse):
		_boom = true
		BossHazard.make(get_parent(), global_position + Vector2(0, -16), "burst", damage, Color(1.0, 0.5, 0.82), {"radius": 42.0, "warn": 0.5, "life": 0.25})
		get_tree().create_timer(0.5, false, true).timeout.connect(func() -> void:
			if is_instance_valid(self):
				queue_free())


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knock := 90.0) -> bool:
	if _end >= 0.0 or _boom or _t < 0.3:
		return false
	Game.sfx("hit", -6.0)
	_end = 0.0
	set_deferred("collision_layer", 0)
	return true
