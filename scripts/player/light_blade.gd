extends Area2D
## 技「光の刃」。まっすぐ飛び、敵に当たるとダメージを与える。壁に当たると消える。

@export var speed := 260.0
@export var life_time := 0.9
@export var pierce := 2          ## 何体までつらぬくか

var _dir := Vector2.RIGHT
var _damage := 10.0
var _hit: Array = []


func launch(dir: Vector2, damage: float) -> void:
	_dir = dir.normalized()
	_damage = damage
	scale.x = 1.0 if _dir.x >= 0.0 else -1.0


func _physics_process(delta: float) -> void:
	life_time -= delta
	modulate.a = clampf(life_time * 5.0, 0.0, 1.0)
	if life_time <= 0.0:
		queue_free()
		return
	position += _dir * speed * delta
	for body in get_overlapping_bodies():
		if body in _hit:
			continue
		_hit.append(body)
		if body.has_method("light_hit"):
			body.light_hit()   # 光の水晶
			queue_free()
			return
		if body.has_method("take_hit"):
			if body.take_hit(_damage, global_position.x - _dir.x * 8.0, 1.0, 60.0):
				Game.sfx("hit", -5.0)
				pierce -= 1
				if pierce <= 0:
					queue_free()
					return
		else:
			queue_free()   # 壁
			return
