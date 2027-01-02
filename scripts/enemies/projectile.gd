extends Area2D
## 飛び道具（矢・衝撃波）。まっすぐ飛び、プレイヤーに当たるとダメージを与える。

@export var speed := 210.0
@export var life_time := 3.0
@export var knockback := 110.0
@export var stop_on_wall := true    ## 壁に当たると消える
@export var rotate_to_aim := true   ## 飛ぶ方向に絵を回す
@export var unblockable := false
@export var fall := 0.0             ## 下向きに引っぱる力（火の玉のように落ちる弾）
@export var homing := 0.0           ## プレイヤーのほうへ曲がる強さ（魔法の弾）
@export var cut_as := ""               ## 剣で壊せる物の種類（shot_cut.gd の KINDS）。"" は壊せない（魔法・衝撃波）
@export var spin := 0.0             ## 絵を回す速さ

var _dir := Vector2.RIGHT
var _damage := 10.0
var _stuck := false
var _spent := false      ## もう当たった（消えるのは次のコマなので、2回当たらないように）
var reflected := false   ## 鏡の盾ではね返された弾（敵に当たるようになる）


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	add_to_group("enemy_shots")


## 鏡の盾ではね返す。向きを逆にして、敵に当たる弾にする
func reflect(power := 1.5) -> void:
	reflected = true
	_dir = -_dir
	_damage *= power
	homing = 0.0
	life_time = maxf(life_time, 1.5)
	collision_mask = 5
	if rotate_to_aim:
		rotation = _dir.angle()


## 剣で壊せるか（地面に刺さった物・はね返した物は 壊せない）
func cut_kind() -> String:
	return "" if _stuck or _spent or reflected else cut_as


func launch(dir: Vector2, damage: float) -> void:
	_dir = dir.normalized()
	_damage = damage
	if rotate_to_aim:
		rotation = _dir.angle()
	else:
		scale.x = 1.0 if _dir.x >= 0.0 else -1.0


func _physics_process(delta: float) -> void:
	life_time -= delta
	if life_time <= 0.0:
		queue_free()
		return
	if _stuck:
		modulate.a = minf(1.0, life_time * 2.0)
		return
	if fall > 0.0:
		var v := _dir * speed + Vector2(0, fall * delta)
		speed = v.length()
		_dir = v.normalized()
	if homing > 0.0:
		var p := get_tree().get_first_node_in_group("player") as Node2D
		if p != null:
			var want := (p.global_position + Vector2(0, -14) - global_position).normalized()
			_dir = _dir.slerp(want, clampf(homing * delta, 0.0, 1.0)).normalized()
	if spin != 0.0:
		rotation += spin * delta
	elif rotate_to_aim and (fall > 0.0 or homing > 0.0):
		rotation = _dir.angle()
	position += _dir * speed * delta
	# 転がりで通りぬけた直後にも当たるように、重なっている間は調べつづける
	for body in get_overlapping_bodies():
		_on_body_entered(body)


func _on_body_entered(body: Node) -> void:
	if _stuck or _spent:
		return
	if reflected:
		if body is Player:
			return
		if body.has_method("take_hit"):
			_spent = true
			body.take_hit(_damage, global_position.x - _dir.x * 8.0, 1.5, 80.0)
			Game.sfx("hit", -4.0)
			queue_free()
			return
	if body is Player:
		if body.take_hit(_damage, global_position.x - _dir.x * 8.0, knockback, unblockable):
			_spent = true
			queue_free()
	elif stop_on_wall:
		_stuck = true
		life_time = minf(life_time, 0.8)
