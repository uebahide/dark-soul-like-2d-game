extends Area2D
## とげ。触れるとダメージを受けて、はじき飛ばされる。

@export var damage := 25.0


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is Player:
			body.take_hit(damage, body.global_position.x - body.facing, 150.0, true)
