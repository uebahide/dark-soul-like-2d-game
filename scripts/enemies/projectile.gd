extends Area2D
## 飛び道具（矢・衝撃波）。まっすぐ飛び、プレイヤーに当たるとダメージを与える。

@export var speed := 210.0
@export var life_time := 3.0
@export var knockback := 110.0
@export var stop_on_wall := true    ## 壁に当たると消える
@export var rotate_to_aim := true   ## 飛ぶ方向に絵を回す
@export var unblockable := false

var _dir := Vector2.RIGHT
var _damage := 10.0
var _stuck := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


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
	position += _dir * speed * delta
	# 転がりで通りぬけた直後にも当たるように、重なっている間は調べつづける
	for body in get_overlapping_bodies():
		_on_body_entered(body)


func _on_body_entered(body: Node) -> void:
	if _stuck:
		return
	if body is Player:
		if body.take_hit(_damage, global_position.x - _dir.x * 8.0, knockback, unblockable):
			queue_free()
	elif stop_on_wall:
		_stuck = true
		life_time = minf(life_time, 0.8)
