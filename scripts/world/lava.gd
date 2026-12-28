extends Area2D
## 溶岩。触れると大きなダメージを受けて、上へはじき飛ばされる。

@export var damage := 35.0


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is Player:
			if body.take_hit(damage, body.global_position.x - body.facing, 120.0, true):
				body.velocity.y = -260.0
