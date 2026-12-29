class_name SkeletonSkull
extends Area2D
## 墓場の骸骨が投げる「自分の頭」。まっすぐ飛び、行ききると体へもどる。行きも帰りも当たる。

const SPEED := 230.0
const OUT_TIME := 0.62      ## この秒数だけ飛んでから、もどる
const MAX_TIME := 3.0       ## なにかあっても、この秒数で必ずもどす

var _body: SkeletonDigger
var _dir := Vector2.RIGHT
var _damage := 10.0
var _time := 0.0
var _back := false
var _hit := false
var _sprite: Sprite2D


func _ready() -> void:
	z_index = 3
	collision_layer = 0
	collision_mask = 3         # かべ（1）と主人公（2）
	add_to_group("enemy_shots")
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	add_child(shape)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/sprites/bone_skull.png")
	add_child(_sprite)


func throw(body: SkeletonDigger, dir: Vector2, damage: float, size: float) -> void:
	_body = body
	_dir = dir.normalized()
	_damage = damage
	scale = Vector2.ONE * size
	_sprite.material = body.sprite.material      # 体と同じ色あいに見せる
	modulate = body.modulate
	Game.sfx("swing", -4.0)


## 鏡の盾ではね返された：すぐ体へもどり、体がよろける
func reflect(_power := 1.5) -> void:
	_turn_back()
	_hit = true
	if is_instance_valid(_body):
		_body.parried()


func _turn_back() -> void:
	if not _back:
		_back = true
		_hit = false           # 帰りも1回だけ当たる


func _physics_process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(_body) or _body.state == Enemy.State.DEAD:
		queue_free()
		return
	rotation += 14.0 * delta * signf(_dir.x)
	if _back:
		var to := _body.global_position + Vector2(_body.facing * 14.0, -32.0) * scale.x - global_position
		if to.length() < 10.0 or _time > MAX_TIME:
			_body.catch_skull()
			queue_free()
			return
		position += to.normalized() * SPEED * 0.85 * delta
	else:
		# だんだんおそくなって、ふわっと止まる
		position += _dir * SPEED * maxf(0.15, 1.0 - _time / OUT_TIME * 0.8) * delta
		if _time >= OUT_TIME:
			_turn_back()
	for b in get_overlapping_bodies():
		if b is Player:
			if not _hit and b.take_hit(_damage, global_position.x - _dir.x * 8.0, 120.0, false):
				_hit = true
				_turn_back()
				_hit = true
		elif not _back:
			_turn_back()
