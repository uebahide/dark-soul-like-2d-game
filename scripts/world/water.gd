extends Area2D
## 水。入っている間、プレイヤーの動きが遅くなり、ジャンプも低くなる。

@export var slow := 0.55   ## 速さの倍率（小さいほど遅い）


func _ready() -> void:
	body_entered.connect(func(b): if b is Player: b.speed_mult = slow)
	body_exited.connect(func(b): if b is Player: b.speed_mult = 1.0)
