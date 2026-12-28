extends Area2D
## 炎の吹き出し口。一定の間かくで炎を吹く。炎が出ている間だけダメージを受ける。

@export var damage := 22.0
@export var on_time := 1.2      ## 炎が出ている秒数
@export var off_time := 1.6     ## 止まっている秒数
@export var start_delay := 0.0  ## 最初にずらす秒数（となりとタイミングをずらすとき）

var _t := 0.0

@onready var flame: Node2D = $Flame
@onready var glow: PointLight2D = $Light


func _ready() -> void:
	_t = -start_delay


func _physics_process(delta: float) -> void:
	_t += delta
	var cycle := fposmod(_t, on_time + off_time)
	var burning := _t >= 0.0 and cycle >= off_time
	var warning := _t >= 0.0 and not burning and cycle >= off_time - 0.45
	# 吹く直前は小さな火で知らせる
	flame.visible = burning or warning
	flame.scale.y = 1.0 if burning else 0.25
	glow.energy = 1.1 if burning else (0.3 if warning else 0.0)
	if burning:
		for body in get_overlapping_bodies():
			if body is Player:
				body.take_hit(damage, body.global_position.x - body.facing, 140.0, true)
