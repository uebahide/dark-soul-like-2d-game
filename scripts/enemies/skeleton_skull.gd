class_name SkeletonSkull
extends Area2D
## 墓場の骸骨が投げる「自分の頭」。まっすぐ飛び、行ききると体へもどる。行きも帰りも当たる。

const SPEED := 230.0
const REBUILD := 2.4        ## くだかれた頭が 組み上がるまでの秒数
const MAX_TIME := 3.0       ## もどりはじめてから、長くてもこの秒数で体につく

var _body: SkeletonDigger
var _dir := Vector2.RIGHT
var _damage := 10.0
var _time := 0.0
var _back := false
var _hit := false
var _sprite: Sprite2D
var _out := 0.62           # この秒数だけ飛んでから、もどる
var _broken := 0.0         # 剣で くだかれてから、また組み上がるまでの残り秒
var _chase := 0.0          # 主人公のほうへ曲がる強さ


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
	add_child(_sprite)


func throw(body: SkeletonDigger, dir: Vector2, damage: float, size: float) -> void:
	_body = body
	_dir = dir.normalized()
	_damage = damage
	_out = body.skull_time
	_chase = body.skull_chase
	_sprite.texture = body.skull_texture
	_sprite.scale = Vector2.ONE / body.dens
	scale = Vector2.ONE * size
	_sprite.material = body.sprite.material      # 体と同じ色あいに見せる
	modulate = body.modulate
	Game.sfx("foe_rush", -4.0)


## 鏡の盾ではね返された：すぐ体へもどり、体がよろける
func reflect(_power := 1.5) -> void:
	_turn_back()
	_hit = true
	if is_instance_valid(_body):
		_body.parried()


## 剣で壊せるか（shot_cut.gd）
func cut_kind() -> String:
	return "bone" if _broken <= 0.0 and not _hit else ""


## くだかれた：体は よろけて、しばらく頭なし。やがて かけらが集まって 体へもどる（帰りは当たらない）
func cut() -> void:
	_broken = REBUILD
	visible = false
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
	if _broken > 0.0:
		_broken -= delta
		if _broken <= 0.0:
			visible = true
			_back = true
			_hit = true
			_time = _out
		return
	rotation += 14.0 * delta * signf(_dir.x)
	if _back:
		var to := _body.global_position + Vector2(_body.facing * 16.0, -_body.skull_height) * scale.x - global_position
		if to.length() < 10.0 or _time > _out + MAX_TIME:
			_body.catch_skull()
			queue_free()
			return
		position += to.normalized() * SPEED * 0.85 * delta
	else:
		if _chase > 0.0 and _body._player_alive():
			# 追いかける頭：主人公のほうへ曲がりつづける
			var want := (_body.player.global_position + Vector2(0, -16) - global_position).normalized()
			_dir = _dir.slerp(want, clampf(_chase * delta, 0.0, 1.0)).normalized()
			position += _dir * SPEED * 0.62 * delta
		else:
			# だんだんおそくなって、ふわっと止まる
			position += _dir * SPEED * maxf(0.15, 1.0 - _time / _out * 0.8) * delta
		if _time >= _out:
			_turn_back()
	for b in get_overlapping_bodies():
		if b is Player:
			if not _hit and b.take_hit(_damage, global_position.x - _dir.x * 8.0, 120.0, false):
				_hit = true
				_turn_back()
				_hit = true
		elif not _back:
			_turn_back()
